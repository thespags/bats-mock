#!/usr/bin/env bats
# The README loads the library at file level, not in setup(). Keep that working.

load "${BATS_TEST_DIRNAME}/../stub"

@test "library loaded at file level can stub and unstub" {
  stub bats-mock-load-style "echo ok"
  [ "$BATS_MOCK_BINDIR" != /bin ]
  [ "$(bats-mock-load-style)" = ok ]
  unstub bats-mock-load-style
}
