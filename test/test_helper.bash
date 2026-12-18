# shellcheck shell=bash
# shellcheck disable=SC2034
# Give every test its own mock directory, so that the suite cannot collide with
# itself (or with leftovers in the shared BATS_TMPDIR) under --jobs.
load_stub_isolated() {
  BATS_TMPDIR="$BATS_TEST_TMPDIR"
  load "${BATS_TEST_DIRNAME}/../stub"
}

# Tests of known defects are skipped unless KNOWN_BUGS=1. Each one asserts the
# behaviour we want, so it fails until the defect is fixed.
known_bug() {
  [ -n "${KNOWN_BUGS:-}" ] || skip "known bug: $1"
}
