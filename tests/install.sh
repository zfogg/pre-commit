#!/bin/sh
set -eu

installer=$(CDPATH= cd -- "$(dirname -- "$0")/../scripts" && pwd -P)/install.sh
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
cd "$scratch"
git init -q
git config core.hooksPath 'custom hooks'

if sh "$installer" --variant=dprint,unknown; then
	printf '%s\n' 'An invalid variant should fail before installing anything.' >&2
	exit 1
fi
test ! -e 'custom hooks'

mkdir -p 'custom hooks' scripts deps/dprint-pre-commit
printf '#!/bin/sh\nexit 0\n' >'custom hooks/pre-commit'
if sh "$installer" --variant=dprint,raplace; then
	printf '%s\n' 'An unmanaged hook should be preserved without --force.' >&2
	exit 1
fi
test ! -e 'custom hooks/pre-commit.dprint'

printf 'echo dprint >>trace\n' >deps/dprint-pre-commit/dprint-pre-commit.sh
printf 'echo raplace >>trace\nexit "${FAIL_RAPLACE:-0}"\n' >scripts/check-raplace-staged.sh
printf 'echo local >>trace\n' >scripts/pre-commit-local.sh
sh "$installer" --force --variant=dprint,raplace

# Old mtimes also catch a rewrite that happens within the same timestamp tick.
touch -t 200102030405 'custom hooks/'pre-commit*
before=$(stat -c '%n %i %y %z' 'custom hooks/'pre-commit*)
sh "$installer" --force --variant=dprint,raplace
sh "$installer" --variant=dprint --variant=raplace
test "$before" = "$(stat -c '%n %i %y %z' 'custom hooks/'pre-commit*)"

sh 'custom hooks/pre-commit'
printf '%s\n' dprint raplace local | cmp - trace
: >trace
if FAIL_RAPLACE=1 sh 'custom hooks/pre-commit'; then
	printf '%s\n' 'A failed variant must stop subsequent hooks.' >&2
	exit 1
fi
printf '%s\n' dprint raplace | cmp - trace

sh "$installer" --variant raplace --variant dprint
: >trace
sh 'custom hooks/pre-commit'
printf '%s\n' raplace dprint local | cmp - trace

sh "$installer"
: >trace
sh 'custom hooks/pre-commit'
printf '%s\n' dprint local | cmp - trace
printf '%s\n' 'Installer checks passed.'
