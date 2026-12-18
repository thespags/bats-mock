#!/usr/bin/env bats
# A stub created in setup_file can be used and removed from a test.

load "${BATS_TEST_DIRNAME}/../stub"

setup_file() {
  stub bats-mock-file-stub "echo ok"
}

@test "a setup_file stub works and unstubs from a test" {
  [ "$(bats-mock-file-stub)" = ok ]
  unstub bats-mock-file-stub
  run command -v bats-mock-file-stub
  [ "$status" -ne 0 ]
}
