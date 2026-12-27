#!/bin/bash
# Tests of the tests: they never act on the real computer (TEST-005).
# shellcheck disable=SC2016 # The stand-ins' bodies expand when they run.
# shellcheck source=tests/testing.sh
. "$(dirname "$0")/testing.sh" || exit 1

computer
check "the home folder is one of ours" has "$HOME" "$WORK/"
run env TMPDIR="$BOX/not-there" bash "$REPO/tests/decky.test.sh"
check "with no temporary folder, no test runs" equal "$CODE" 1
check "and it says so" has "$OUT" "No tests were run: there is no temporary folder."
check "nothing was checked" lacks "$OUT" "passed"
stub mktemp '[[ $* == *box.* ]] && exit 1; exec env PATH=/usr/bin mktemp "$@"'
run bash "$REPO/tests/decky.test.sh"
check "the same when only the second one fails" equal "$CODE $OUT" "1 No tests were run: there is no temporary folder."

finish
