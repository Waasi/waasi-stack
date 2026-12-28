#!/bin/sh
set -eu

source=$(cd "$(dirname "$0")/../files" && pwd)
target=$(git rev-parse --show-toplevel)

[ -f "$target/go.mod" ] || {
	echo "no go.mod in $target: run go mod init first" >&2
	exit 1
}

cd "$source"
find . -type f | sed 's|^\./||' | LC_ALL=C sort | while IFS= read -r file; do
	if [ ! -e "$target/$file" ] && [ ! -L "$target/$file" ]; then
		mkdir -p "$(dirname "$target/$file")"
		cp -p "$file" "$target/$file"
		echo "created  $file"
	elif cmp -s "$file" "$target/$file"; then
		echo "same     $file"
	else
		echo "merge    $file"
		echo "----- our version of $file"
		cat "$file"
		echo "----- end of $file"
	fi
done
