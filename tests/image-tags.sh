#!/bin/sh
# Tests scripts/image-tags.sh, the tags a build of a branch or a Git tag
# publishes. Run by `make check`.
set -eu

cd "$(dirname "$0")/.."

failures=0
tags() { scripts/image-tags.sh "$@" 2>/dev/null | tr '\n' ' ' | sed 's/ $//'; }
expect() { # expect <wanted> <kind> <name>
    want=$1; shift
    got=$(tags "$@" || true)
    if [ "$got" = "$want" ]; then
        echo "ok   $* -> $want"
    else
        echo "FAIL $* -> '$got', wanted '$want'"; failures=$((failures + 1))
    fi
}
refuses() { # refuses <kind> <name>
    if scripts/image-tags.sh "$@" >/dev/null 2>&1; then
        echo "FAIL $* is accepted"; failures=$((failures + 1))
    else
        echo "ok   $* is refused"
    fi
}

expect latest branch main
expect ci-test branch ci-test
expect 0.1.0 tag 0.1.0
expect 12.3.45 tag 12.3.45
expect "0.1.0-dev early-access" tag 0.1.0-dev
expect "0.2.0-rc.1 early-access" tag 0.2.0-rc.1
refuses tag v0.1.0
refuses tag 0.1
refuses tag 0.1.0-
refuses tag "0.1.0 x"
refuses tag "$(printf '0.1.0\nlatest')"
refuses other 0.1.0

[ "$failures" -eq 0 ] || { echo "$failures failed"; exit 1; }
