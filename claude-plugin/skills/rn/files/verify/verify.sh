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
	adb devices | awk 'NR > 1 && $2 == "device" { print $1; exit }'
}

metro_is_running() {
	curl -fs "$metro_url" >/dev/null 2>&1
}

start_metro() {
	metro_is_running && return
	CI=1 node "$(node -p "require.resolve('expo/bin/cli')")" start --port 8081 >"$evidence/metro.log" 2>&1 &
	metro_pid=$!
	tries=0
	until metro_is_running; do
		tries=$((tries + 1))
		[ "$tries" -lt 60 ] && kill -0 "$metro_pid" 2>/dev/null || fail "Metro didn't start. See $evidence/metro.log."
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

rm -rf "$evidence"
mkdir -p "$evidence"
trap stop_metro EXIT
trap 'exit 1' INT TERM

start_metro
if [ "$platform" = ios ]; then
	CI=1 npx expo run:ios --no-bundler --device "$device"
else
	CI=1 npx expo run:android --no-bundler
fi

id=$(app_id)
[ -n "$id" ] || fail "app.json has no app ID for $platform. Set ios.bundleIdentifier or android.package."

maestro --device "$device" test \
	--env APP_ID="$id" \
	--test-output-dir "$evidence" \
	--format junit --output "$evidence/report.xml" \
	.maestro/ || fail "A flow failed. See $evidence/."

echo "verify: every flow passed on $platform. Screenshots and recordings are in $evidence/."
