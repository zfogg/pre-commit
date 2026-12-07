#!/bin/sh
set -eu

usage() {
	printf '%s\n' 'Usage: scripts/install.sh [--help] [--variant=dprint | --variant dprint]' \
		'Run from inside the Git repository that should receive the hook.' \
		'Install the dprint pre-commit hook and its helper. The default variant is dprint.'
}

case "$#:${1:-}" in
0: | 1:--variant=dprint) ;;
2:--variant) [ "$2" = dprint ] || { usage >&2; exit 1; } ;;
1:--help) usage; exit 0 ;;
*) usage >&2; exit 1 ;;
esac

source_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
root=$(git rev-parse --show-toplevel)
cd "$root"
hook_dir=$(git rev-parse --path-format=absolute --git-path hooks)
hook="$hook_dir/pre-commit"
helper="$hook_dir/dprint-pre-commit.sh"
hook_source="$source_dir/git-hooks/pre-commit.dprint"
helper_source="$source_dir/dprint-pre-commit.sh"

check_destination() {
	if [ -e "$2" ] || [ -L "$2" ]; then
		if [ -f "$2" ] && [ -x "$2" ] && cmp -s "$1" "$2"; then
			return 0
		fi
		printf 'File already exists at %s. Add a call to dprint-pre-commit.sh to your existing hook.\n' "$2" >&2
		exit 1
	fi
}

check_destination "$hook_source" "$hook"
if [ ! -f deps/dprint-pre-commit/dprint-pre-commit.sh ]; then
	check_destination "$helper_source" "$helper"
	mkdir -p "$hook_dir"
	if [ ! -f "$helper" ]; then
		install -m 755 "$helper_source" "$helper"
	fi
fi
if [ ! -f "$hook" ]; then
	mkdir -p "$hook_dir"
	install -m 755 "$hook_source" "$hook"
fi
printf 'The dprint pre-commit hook is ready at %s\n' "$hook"
