#!/bin/sh
set -eu

usage() {
	printf '%s\n' 'Usage: scripts/install.sh [--variant dprint,raplace] [--force]' \
		'Run from inside the Git repository that should receive the hook.' \
		'Repeat --variant or give a comma-separated list. The default is dprint.' \
		'--force allows replacing an existing pre-commit hook.'
}

variants=
force=false
while [ "$#" -gt 0 ]; do
	case "$1" in
	--variant) shift; [ "$#" -gt 0 ] || { usage >&2; exit 1; }; list=$1 ;;
	--variant=*) list=${1#*=} ;;
	--force) force=true; shift; continue ;;
	-h|--help) usage; exit 0 ;;
	*) usage >&2; exit 1 ;;
	esac
	while :; do
		variant=${list%%,*}
		case "$variant" in
		dprint|raplace) ;;
		*) printf 'Unknown pre-commit variant: %s\n' "$variant" >&2; exit 1 ;;
		esac
		case " $variants " in
		*" $variant "*) ;;
		*) variants="${variants:+$variants }$variant" ;;
		esac
		case "$list" in *,*) list=${list#*,} ;; *) break ;; esac
	done
	shift
done
variants=${variants:-dprint}

source_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
root=$(git rev-parse --show-toplevel)
cd "$root"
hook_dir=$(git rev-parse --path-format=absolute --git-path hooks)
case "$hook_dir" in /*|[A-Za-z]:/*) ;; *) hook_dir="$root/$hook_dir" ;; esac
hook="$hook_dir/pre-commit"
marker='# Managed by zfogg/pre-commit'

dispatcher() {
	printf '%s\n' '#!/bin/sh' "$marker" 'set -eu' \
		'hook_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)' \
		'cd "$(git rev-parse --show-toplevel)"' \
		'for bin in "$PWD/web/node_modules/.bin" "$PWD/node_modules/.bin"; do' \
		'	if [ -d "$bin" ]; then PATH="$bin:$PATH"; fi' \
		'done' 'export PATH'
	for variant in $variants; do
		printf 'sh "$hook_dir/pre-commit.%s"\n' "$variant"
	done
	printf '%s\n' 'if [ -f scripts/pre-commit-local.sh ]; then' \
		'	sh scripts/pre-commit-local.sh' 'fi'
}

conflict() {
	printf 'File already exists at %s. Move it aside or pass --force to replace it.\n' "$1" >&2
	exit 1
}

# Check all destinations before changing the installation.
managed=false
if [ -f "$hook" ] && ! [ -L "$hook" ] && grep -Fxq "$marker" "$hook"; then
	managed=true
fi
check_file() {
	if [ -d "$2" ]; then conflict "$2"; fi
	if [ -e "$2" ] || [ -L "$2" ]; then
		if [ -f "$2" ] && [ -x "$2" ] && cmp -s "$1" "$2"; then return; fi
		if ! $force && { [ -L "$2" ] || ! $managed; }; then conflict "$2"; fi
	fi
}
if [ -e "$hook" ] || [ -L "$hook" ]; then
	if [ -d "$hook" ]; then conflict "$hook"; fi
	if ! [ -f "$hook" ] || ! dispatcher | cmp -s - "$hook"; then
		if ! $force && { [ -L "$hook" ] ||
			{ ! grep -Fxq "$marker" "$hook" &&
				! cmp -s "$source_dir/git-hooks/pre-commit.dprint" "$hook"; }; }; then
			conflict "$hook"
		fi
	fi
fi

for variant in $variants; do
	file="pre-commit.$variant"
	destination="$hook_dir/$file"
	check_file "$source_dir/git-hooks/$file" "$destination"
done
case " $variants " in
*" dprint "*)
	if [ ! -f deps/dprint-pre-commit/dprint-pre-commit.sh ]; then
		helper="$hook_dir/dprint-pre-commit.sh"
		check_file "$source_dir/dprint-pre-commit.sh" "$helper"
	fi
	;;
esac

mkdir -p "$hook_dir"
temporary=
trap 'if [ -n "$temporary" ]; then rm -f -- "$temporary"; fi' EXIT
trap 'exit 1' HUP INT TERM

# Compare before creating a temporary file or changing any permissions.
install_file() {
	if [ -f "$2" ] && [ -x "$2" ] && cmp -s "$1" "$2"; then return; fi
	temporary=$(mktemp "$hook_dir/.pre-commit.XXXXXXXX")
	install -m 755 "$1" "$temporary"
	mv -f -- "$temporary" "$2"
	temporary=
}

for variant in $variants; do
	file="pre-commit.$variant"
	install_file "$source_dir/git-hooks/$file" "$hook_dir/$file"
done
if [ -n "${helper:-}" ]; then
	install_file "$source_dir/dprint-pre-commit.sh" "$helper"
fi
if ! [ -f "$hook" ] || ! [ -x "$hook" ] || ! dispatcher | cmp -s - "$hook"; then
	temporary=$(mktemp "$hook_dir/.pre-commit.XXXXXXXX")
	dispatcher >"$temporary"
	chmod 755 "$temporary"
	mv -f -- "$temporary" "$hook"
	temporary=
fi
printf 'Pre-commit hooks ready at %s (%s)\n' "$hook" "$variants"
