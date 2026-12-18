#!/usr/bin/env bats
# Stubbing a tool that the library itself uses must not recurse.

setup() {
  load test_helper
  load_stub_isolated
}

check_tool() {
  stub "$1" "echo fake" "echo unused"
  [ "$("$1")" = fake ]
  # A failing unstub exercises the most of the library.
  run unstub "$1"
  [ "$status" -eq 1 ]
}

@test "cat can be stubbed" { check_tool cat; }
@test "rm can be stubbed" { check_tool rm; }
@test "tr can be stubbed" { check_tool tr; }

@test "mkdir, ln and touch stubs are not consumed by stub itself" {
  stub mkdir "echo fake"
  stub ln "echo fake"
  stub touch "echo fake"
  stub other "echo ok"
  [ "$(other)" = ok ]
  unstub other
  run unstub mkdir
  [ "$status" -eq 1 ]
}
