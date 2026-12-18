#!/usr/bin/env bats
# shellcheck disable=SC2016,SC2164
# Isolation of the library from the test that uses it, and failure messages.

bats_require_minimum_version 1.5.0

setup() {
  load test_helper
  load_stub_isolated
  cd "$BATS_TEST_TMPDIR"
}

@test "a plan command sees the test's own exported variables" {
  export expected=1 plain=2 plain_command=3 words=4 matched=5 errors=6 patterns=7 arguments=8
  stub mytool 'x : echo "$expected$plain$plain_command$words$matched$errors$patterns$arguments"'
  [ "$(mytool x)" = 12345678 ]
  unstub mytool
}

@test "fake programs in the test's own tmp bin are left alone" {
  mkdir "$BATS_TEST_TMPDIR/bin"
  echo mine >"$BATS_TEST_TMPDIR/bin/mytool"
  stub mytool "true"
  mytool
  unstub mytool
  [ "$(cat "$BATS_TEST_TMPDIR/bin/mytool")" = mine ]
}

@test "an empty quoted pattern does not match a missing argument" {
  stub mytool "-m '' : true"
  run -127 mytool -m
  run unstub mytool
  [ "$status" -eq 1 ]
}

@test "a name that would share a current stub's variables is refused" {
  stub my.tool "echo dot"
  run stub my-tool "echo dash"
  [ "$status" -eq 1 ]
  run stub_repeated my-tool "echo dash"
  [ "$status" -eq 1 ]
  [ "$(my.tool)" = dot ]
  unstub my.tool
  stub my-tool "echo dash"
  [ "$(my-tool)" = dash ]
  unstub my-tool
}

@test "a repeated stub reports the minimum number of calls" {
  stub_repeated mytool "a : true" "b : true"
  mytool a
  run unstub mytool
  [ "${lines[0]}" = "mytool: expected at least 2 invocations, got 1" ]
}

@test "the expected line ignores a quoted reading that eats into the command" {
  stub mytool "don't : echo 'x : y'"
  run -127 mytool other
  run unstub mytool
  [ "${lines[1]}" = "  expected: don't" ]
}

@test "failure messages show empty arguments" {
  stub mytool "x : true"
  run -127 mytool commit -m ''
  run unstub mytool
  [ "${lines[2]}" = "  got:      commit -m ''" ]
}
