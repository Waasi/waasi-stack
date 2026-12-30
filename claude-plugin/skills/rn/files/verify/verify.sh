#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

evidence=evidence/maestro
metro_url=http://localhost:8081/status
metro_pid=''

fail() {
	printf 'verify: %s\n' "$1" >&2
	exit 1
}

stop_metro() {
	[ -n "$metro_pid" ] || return 0
	kill "$metro_pid" 2>/dev/null || true
	wait "$metro_pid" 2>/dev/null || true
}

ios_device() {
	command -v xcrun >/dev/null || return 0
	xcrun simctl list devices booted | sed -nE 's/.*\(([0-9A-F-]{36})\) \(Booted\).*/\1/p' | head -n 1
}

android_device() {
	command -v adb >/dev/null || return 0
	adb devices | awk 'NR > 1 && $2 == "device" && /^emulator-/ { print $1; exit }'
}

emulator_name() {
	adb -s "$device" emu avd name | node -p 'require("fs").readFileSync(0, "utf8").trim().split(/[\r\n]+/)[0]'
}

metro_is_running() {
	curl -fs "$metro_url" >/dev/null 2>&1
}

metro_serves_this_project() {
	curl -fs -D - -o /dev/null "$metro_url" | node -e '
		const { readFileSync, realpathSync } = require("fs");
		const header = /^X-React-Native-Project-Root: *(.*?)\r?$/im.exec(readFileSync(0, "utf8"));
		const root = header && decodeURI(header[1]);
		process.exit(root && realpathSync(root) === realpathSync(".") ? 0 : 1);
	' 2>/dev/null
}

start_metro() {
	if metro_is_running; then
		metro_serves_this_project && return
		fail 'The server on port 8081 belongs to another project. Stop it, then try again.'
	fi
	CI=1 node "$(node -p "require.resolve('expo/bin/cli')")" start --port 8081 >"$evidence/metro.log" 2>&1 &
	metro_pid=$!
	tries=0
	until metro_is_running; do
		tries=$((tries + 1))
		if [ "$tries" -ge 60 ] || ! kill -0 "$metro_pid" 2>/dev/null; then
			tail -n 40 "$evidence/metro.log" >&2
			fail "Metro didn't start. The full log is in $evidence/metro.log."
		fi
		sleep 1
	done
}

app_id() {
	npx expo config --json | node -p "
		const config = JSON.parse(require('fs').readFileSync(0, 'utf8'));
		('$platform' === 'ios' ? config.ios?.bundleIdentifier : config.android?.package) ?? ''"
}

command -v maestro >/dev/null ||
	fail 'Maestro is missing. Install its CLI: https://docs.maestro.dev/maestro-cli/how-to-install-maestro-cli'

platform=${VERIFY_PLATFORM:-}
if [ -z "$platform" ]; then
	if [ -n "$(ios_device)" ]; then platform=ios; else platform=android; fi
fi
case $platform in
ios) device=$(ios_device) ;;
android) device=$(android_device) ;;
*) fail "VERIFY_PLATFORM is '$platform'. Use ios or android." ;;
esac
[ -n "$device" ] || case $platform in
ios) fail 'No iOS simulator is running. Open one from Xcode, or run: xcrun simctl boot "<device name>"' ;;
android) fail 'No Android emulator is running. Start one from Android Studio, or run: emulator -avd <name>. adb must be on your PATH.' ;;
esac

if [ "$platform" = android ]; then
	build_device=$(emulator_name)
	[ -n "$build_device" ] || fail "$device didn't give its name. Restart the emulator, then try again."
else
	build_device=$device
fi

rm -rf "$evidence"
mkdir -p "$evidence"
trap stop_metro EXIT
trap 'exit 1' INT TERM

start_metro
CI=1 npx expo "run:$platform" --no-bundler --device "$build_device"

id=$(app_id)
[ -n "$id" ] || fail "app.json has no app ID for $platform. Set ios.bundleIdentifier or android.package."

maestro --device "$device" test \
	--env APP_ID="$id" \
	--test-output-dir "$evidence" \
	--format junit --output "$evidence/report.xml" \
	.maestro/ || fail "A flow failed. See $evidence/."

echo "verify: every flow passed on $platform. Screenshots and recordings are in $evidence/."
