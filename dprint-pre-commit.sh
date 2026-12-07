#!/bin/sh
set -eu

root=$(git rev-parse --show-toplevel)
cd "$root"

if git diff --cached --quiet --diff-filter=ACMR; then
	exit 0
else
	status=$?
	[ "$status" -eq 1 ] || exit "$status"
fi

if ! command -v dprint >/dev/null 2>&1; then
	printf '%s\n' 'dprint is missing. Install dprint and make sure it is on PATH.' >&2
	exit 1
fi

# Format the staged snapshot so the patch cannot pick up unstaged edits.
git_dir=$(git rev-parse --absolute-git-dir)
index=$(git rev-parse --path-format=absolute --git-path index)
temp_root=$(CDPATH= cd -- "${TMPDIR:-/tmp}" && pwd -P)
scratch=
trap '[ -z "$scratch" ] || rm -rf -- "$scratch"' EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM
scratch=$(mktemp -d "$temp_root/dprint-pre-commit.XXXXXXXXXX")
mkdir "$scratch/tree"
git checkout-index --all --prefix="$scratch/tree/"
patch="$scratch/format.patch"
(
	cd "$scratch/tree"
	export GIT_DIR="$git_dir" GIT_INDEX_FILE="$index" GIT_WORK_TREE="$PWD"
	# Each snapshot has a unique path, so its incremental cache cannot be reused.
	dprint fmt --staged --allow-no-files --incremental=false
	dprint check --staged --allow-no-files --incremental=false
	git diff --binary --no-ext-diff --no-textconv >"$patch"
)
if [ -s "$patch" ]; then
	git apply --cached "$patch"
	if git apply --check "$patch" 2>/dev/null; then
		git apply "$patch"
	else
		printf '%s\n' 'Formatted the staged snapshot. The working tree has overlapping edits.' >&2
	fi
fi
