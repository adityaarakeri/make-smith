#!/bin/sh
# Run only in a trusted project. Even make -n can execute code.
set -eu
for goal do
    case "$goal" in
        ''|-*|*[!a-zA-Z0-9_./-]*) echo "Expected a target name, got '$goal'" >&2; exit 2 ;;
    esac
done
if [ -n "${MAKE_BIN:-}" ]; then
    set_make=$MAKE_BIN
else
    set_make=
    for candidate in make gmake; do
        case $("$candidate" --version 2>/dev/null) in
            "GNU Make "*) set_make=$candidate; break ;;
        esac
    done
fi
case $("$set_make" --version 2>/dev/null) in
    "GNU Make "*) ;;
    *) echo "Set MAKE_BIN to a GNU Make executable" >&2; exit 2 ;;
esac
"$set_make" help
for goal do
    "$set_make" -n "$goal"
done
