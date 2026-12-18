#!/bin/sh
# Exercise the published example and validator in disposable, trusted projects.
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd)
validator=$root/scripts/validate-makefile.sh
work=$(mktemp -d "${TMPDIR:-/tmp}/make-smith.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
cd "$work"
fail() { echo "FAIL ($PWD) $*" >&2; exit 1; }

mkdir go
cd go
awk '/^```makefile$/ { inside=1; next } inside && /^```$/ { exit } inside' \
    "$root/references/examples.md" > Makefile
echo '$(error unexpected dotenv evaluation)' > .env
(
    unset NO_COLOR
    "${MAKE_BIN:-make}" COLOR=0 > plain.log
    "${MAKE_BIN:-make}" COLOR=1 help > color.log
    NO_COLOR=1 "${MAKE_BIN:-make}" COLOR=1 help > muted.log
    grep -F 'Show available targets' plain.log >/dev/null || fail 'default goal is not help'
    grep -F "$(printf '\033[')" color.log >/dev/null || fail 'missing ANSI color'
    cmp plain.log muted.log || fail 'NO_COLOR did not restore plain help'
)
sh "$validator" build test clean > validation.log
grep -F 'go build' validation.log >/dev/null || fail 'missing build dry run'
grep -F 'go test' validation.log >/dev/null || fail 'missing test dry run'
mkdir bin my build 'my build'
touch bin/service bin/keep my/keep build/keep 'my build/keep'
"${MAKE_BIN:-make}" clean BIN_DIR='my build'
test ! -e bin/service || fail 'clean left the binary'
mv bin saved
ln -s saved bin
touch saved/service
if "${MAKE_BIN:-make}" clean >symlink.log 2>&1; then fail 'accepted symlinked bin'; fi
for file in saved/service saved/keep my/keep build/keep 'my build/keep'; do
    test -f "$file" || fail "clean deleted $file"
done
cd ..

# These small Makefiles exercise the validator, not stack detection.
fixture() {
    mkdir "$1"
    cat > "$1/Makefile" <<'MAKE'
.PHONY: help check
help:
	@echo 'check  Run project checks'
check:
	@touch unexpected-execution
MAKE
    printf '\t@%s\n' "$2" >> "$1/Makefile"
    (cd "$1"
     sh "$validator" check > validation.log
     grep -F "$2" validation.log >/dev/null || fail 'missing check dry run'
     test ! -f unexpected-execution || fail 'ran check during validation')
}
fixture rust 'cargo test --workspace'
fixture python 'uv run pytest'
fixture node 'pnpm run test'
fixture cpp 'c++ -MMD -MP -c src/main.cpp -o build/main.o'

mkdir mixed
mv rust node mixed/
cd mixed
cat > Makefile <<'MAKE'
.PHONY: help check api web
help:
	@echo 'check  Check both packages'
check: api web
api:
	@$(MAKE) -C rust check
web:
	@$(MAKE) -C node check
MAKE
sh "$validator" check > validation.log
"${MAKE_BIN:-make}" -j2 -n check > parallel.log
for command in 'cargo test --workspace' 'pnpm run test'; do
    grep -F "$command" parallel.log >/dev/null || fail "missing parallel command $command"
done
for package in rust node; do
    test ! -f "$package/unexpected-execution" || fail "ran $package checks"
done
if sh "$validator" missing >missing.log 2>&1; then fail 'accepted missing target'; fi
printf 'broken:\n    echo spaces\n' >> Makefile
if sh "$validator" check >broken.log 2>&1; then fail 'accepted spaces in recipe'; fi
if command -v agy >/dev/null 2>&1; then
    agy plugin validate --strict "$root" >/dev/null || fail 'agy plugin validation failed'
    mkdir "$work/agy-home"
    HOME="$work/agy-home" agy plugin install "$root" >/dev/null || fail 'agy plugin install failed'
    HOME="$work/agy-home" agy plugin list --json > "$work/agy-plugins.json" || fail 'agy plugin list failed'
    grep -F '"make-smith"' "$work/agy-plugins.json" >/dev/null || fail 'make-smith missing from agy plugin list'
    for file in SKILL.md references/examples.md scripts/validate-makefile.sh; do
        test -f "$work/agy-home/.gemini/config/plugins/make-smith/$file" || fail "missing staged plugin file $file"
    done
fi
echo 'All Make-Smith tests passed.'
