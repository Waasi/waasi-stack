#!/bin/sh
set -u

files=$(cd "$(dirname "$0")/.." && pwd)/claude-plugin/skills/rn/files
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT

stub() {
	printf '#!/bin/sh\n%s\n' "$2" >"$bin/$1"
	chmod +x "$bin/$1"
}

expo_cli() {
	mkdir -p "$project/node_modules/expo/bin"
	printf '%s\n' "$1" >"$project/node_modules/expo/bin/cli"
}

new_project() {
	project=$(mktemp -d "$root/project.XXXXXX")
	bin=$project/bin
	mkdir "$bin"
	cp -R "$files/verify" "$files/.maestro" "$project/"
	for tool in sh dirname awk sed head node mkdir rm cat sleep touch tail; do ln -s "$(command -v "$tool")" "$bin/$tool"; done
}

metro_serves() {
	stub curl "printf 'HTTP/1.1 200 OK\r\nX-React-Native-Project-Root: $1\r\n\r\n'"
}

adb_lists() {
	stub adb "case \$* in
devices) printf 'List of devices attached\n$1' ;;
'-s emulator-5554 emu avd name') printf 'Pixel_9\r\nOK\r\n' ;;
'-s emulator-5556 emu avd name') printf 'Pixel_Tablet\r\nOK\r\n' ;;
esac"
}

working_stubs() {
	metro_serves "$project"
	adb_lists 'emulator-5554\tdevice\n'
	stub npx 'echo "npx $*" >>calls.log
case $2 in config) echo "{\"android\":{\"package\":\"com.example.app\"},\"ios\":{\"bundleIdentifier\":\"com.example.ios\"}}" ;; esac'
	stub maestro 'echo "maestro $*" >>calls.log; touch evidence/maestro/first-screen.png'
}

verify() { (cd "$project" && env -i PATH="$bin" HOME="$root" "$@" ./verify/verify.sh); }

expect() {
	name=$1 want=$2 text=$3
	shift 3
	output=$("$@" 2>&1)
	got=$?
	if [ "$got" -eq "$want" ] && printf '%s\n' "$output" | grep -qF -- "$text"; then
		printf 'ok    %s\n' "$name"
	else
		printf 'FAIL  %s (exit %s, wanted %s with: %s)\n%s\n' "$name" "$got" "$want" "$text" "$output"
	fi
}

test_missing_tools() {
	new_project
	expect 'missing Maestro says how to install it' 1 'Install its CLI' verify
	stub maestro 'exit 0'
	expect 'a missing emulator says how to start one' 1 'No Android emulator is running' verify
	stub adb 'printf "List of devices attached\nemulator-5554\toffline\n"'
	expect 'an offline emulator does not count' 1 'No Android emulator is running' verify
	stub adb 'printf "List of devices attached\nR5CT20ABCDE\tdevice\n"'
	expect 'a phone does not count' 1 'No Android emulator is running' verify
	expect 'a missing simulator says how to start one' 1 'No iOS simulator is running' verify VERIFY_PLATFORM=ios
	expect 'an unknown platform is rejected' 1 'Use ios or android' verify VERIFY_PLATFORM=web
}

test_android() {
	new_project
	working_stubs
	mkdir -p "$project/evidence/maestro"
	touch "$project/evidence/maestro/old.png"
	expect 'flows pass on Android' 0 'every flow passed on android' verify
	expect 'the app is built without a second bundler' 0 'expo run:android --no-bundler --device Pixel_9' cat "$project/calls.log"
	expect 'flows get the app ID from the config' 0 '--device emulator-5554 test --env APP_ID=com.example.app' cat "$project/calls.log"
	expect 'only this run is in the evidence' 0 'first-screen.png' ls "$project/evidence/maestro"
	expect 'earlier evidence is gone' 1 '' test -e "$project/evidence/maestro/old.png"
	adb_lists 'R5CT20ABCDE\tdevice\nemulator-5556\tdevice\n'
	expect 'an emulator is chosen over a phone' 0 'every flow passed on android' verify
	expect 'the build goes to that emulator' 0 'run:android --no-bundler --device Pixel_Tablet' cat "$project/calls.log"
	expect 'the flows run on that emulator' 0 'maestro --device emulator-5556' cat "$project/calls.log"
	stub maestro 'exit 1'
	expect 'a failing flow fails verify' 1 'A flow failed' verify
}

test_ios() {
	new_project
	working_stubs
	stub xcrun 'echo "    iPhone 17 (AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE) (Booted)"'
	expect 'a booted simulator is preferred' 0 'every flow passed on ios' verify
	expect 'the build goes to that simulator' 0 'run:ios --no-bundler --device AAAAAAAA-BBBB' cat "$project/calls.log"
	expect 'the platform can be chosen' 0 'every flow passed on android' verify VERIFY_PLATFORM=android
}

test_failures() {
	new_project
	working_stubs
	adb_lists 'emulator-5558\tdevice\n'
	expect 'an emulator without a name says what to do' 1 "emulator-5558 didn't give its name" verify
	working_stubs
	stub npx 'case $2 in run:android) exit 1 ;; esac'
	expect 'a failed build fails verify' 1 '' verify
	stub npx 'case $2 in config) echo "{}" ;; esac'
	expect 'a missing app ID says what to set' 1 'Set ios.bundleIdentifier or android.package' verify
	stub curl 'exit 7'
	expo_cli 'console.error("bad metro.config.js"); process.exit(1)'
	expect 'Metro failing to start fails verify' 1 "Metro didn't start" verify
	expect 'the reason Metro failed is printed' 1 'bad metro.config.js' verify
	metro_serves "$root"
	expect 'Metro from another project is not reused' 1 'belongs to another project' verify
	stub curl 'exit 0'
	expect 'an unidentified server on the port is not reused' 1 'belongs to another project' verify
	stub curl '[ -f metro.pid ]'
	expo_cli 'require("fs").writeFileSync("metro.pid", String(process.pid)); process.on("SIGTERM", () => setTimeout(process.exit, 500)); setTimeout(() => {}, 30000)'
	stub npx 'case $2 in start) node node_modules/expo/bin/cli start & wait ;; config) echo "{\"android\":{\"package\":\"a\"}}" ;; esac'
	expect 'verify starts Metro when needed' 0 'every flow passed' verify
	expect 'verify stops the Metro it started' 1 '' kill -0 "$(cat "$project/metro.pid")"
}

for test in test_missing_tools test_android test_ios test_failures; do
	"$test" >"$root/$test.log" 2>&1 &
done
wait
cat "$root"/*.log
if grep -q '^FAIL' "$root"/*.log; then
	echo "$(cat "$root"/*.log | grep -c '^FAIL') failed."
	exit 1
fi
echo 'All passed.'
