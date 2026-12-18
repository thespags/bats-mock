#!/usr/bin/env bats
# Current, intended behaviour of stub, stub_repeated, unstub and binstub.

bats_require_minimum_version 1.5.0

setup() {
  load test_helper
  load_stub_isolated
}

@test "stub puts an executable shim first on PATH" {
  stub mytool
  [ "$(command -v mytool)" = "$BATS_MOCK_BINDIR/mytool" ]
  [ -x "$BATS_MOCK_BINDIR/mytool" ]
}

@test "plan lines are consumed in order" {
  stub mytool "a : echo first" "a : echo second"
  [ "$(mytool a)" = first ]
  [ "$(mytool a)" = second ]
  unstub mytool
}

@test "a plan line without ' : ' accepts any arguments" {
  stub mytool "echo ran"
  run mytool anything at all
  [ "$status" -eq 0 ]
  [ "$output" = ran ]
  unstub mytool
}

@test "arguments are matched as glob patterns" {
  stub mytool "--id=* */foo ? : echo ok"
  run mytool --id=42 /tmp/foo x
  [ "$output" = ok ]
  unstub mytool
}

@test "pattern globs are not expanded against the filesystem" {
  cd "$BATS_TEST_TMPDIR"
  touch decoy
  stub mytool "* : echo ok"
  run mytool something-else
  [ "$output" = ok ]
  unstub mytool
}

@test "patterns are data and are never evaluated as shell code" {
  cd "$BATS_TEST_TMPDIR"
  stub mytool '2>err $(touch${IFS}pwned) (x) : echo ok'
  run mytool '2>err' '$(touch${IFS}pwned)' '(x)'
  [ "$output" = ok ]
  [ ! -e pwned ]
  [ ! -e err ]
  unstub mytool
}

@test "arguments beyond the patterns are ignored (prefix match)" {
  stub mytool "a : echo ok"
  run mytool a b c
  [ "$output" = ok ]
  unstub mytool
}

@test "the command sees the arguments and the caller's stdin" {
  stub mytool 'echo "$2 $1"; cat'
  run bash -c 'echo from-stdin | mytool one two'
  [ "${lines[0]}" = "two one" ]
  [ "${lines[1]}" = from-stdin ]
  unstub mytool
}

@test "the command's exit status is returned and does not fail the plan" {
  stub mytool "exit 3"
  run mytool
  [ "$status" -eq 3 ]
  unstub mytool
}

@test "inspect_args quotes arguments with spaces and quotes" {
  stub mytool 'inspect_args "$@"'
  run mytool plain 'two words' 'a"b' 'say "hi"'
  [ "$output" = "plain \"two words\" 'a\"b' \"say \\\"hi\\\"\"" ]
  unstub mytool
}

@test "a mismatched call exits 127 and fails unstub" {
  stub mytool "a : echo ok"
  run -127 mytool b
  run unstub mytool
  [ "$status" -eq 1 ]
}

@test "a missing argument is a mismatch" {
  stub mytool "a b : echo ok"
  run -127 mytool a
  run unstub mytool
  [ "$status" -eq 1 ]
}

@test "one mismatch fails unstub even if later calls match" {
  stub mytool "a : echo 1" "b : echo 2"
  run -127 mytool wrong
  run mytool b
  [ "$output" = 2 ]
  run unstub mytool
  [ "$status" -eq 1 ]
}

@test "calling more often than planned fails" {
  stub mytool "echo once"
  mytool
  run -127 mytool
  run unstub mytool
  [ "$status" -eq 1 ]
}

@test "calling less often than planned fails unstub" {
  stub mytool "echo 1" "echo 2"
  mytool
  run unstub mytool
  [ "$status" -eq 1 ]
}

@test "a stub with an empty plan rejects any call" {
  stub mytool
  run -127 mytool
  run unstub mytool
  [ "$status" -eq 1 ]
}

@test "unstub removes the shim, plan and run files, even on failure" {
  stub mytool "echo 1" "echo 2"
  mytool
  run unstub mytool
  [ ! -e "$BATS_MOCK_BINDIR/mytool" ]
  [ ! -e "$BATS_MOCK_TMPDIR/mytool-stub-plan" ]
  [ ! -e "$BATS_MOCK_TMPDIR/mytool-stub-run" ]
}

@test "unstub of a program that was never stubbed fails" {
  run -127 unstub nothing-stubbed
}

@test "re-stubbing after unstub starts a fresh plan" {
  stub mytool "echo old"
  mytool
  unstub mytool
  stub mytool "echo new"
  [ "$(mytool)" = new ]
  unstub mytool
}

@test "stubs for different programs are independent" {
  stub my-tool "echo dash"
  stub other "echo other"
  [ "$(other)" = other ]
  [ "$(my-tool)" = dash ]
  [ -n "$MY_TOOL_STUB_PLAN" ]
  unstub my-tool
  unstub other
}

@test "STUB_DEBUG logs each invocation to the given fd" {
  stub mytool "true"
  export MYTOOL_STUB_DEBUG=9
  mytool x y 9>"$BATS_TEST_TMPDIR/log"
  [ "$(cat "$BATS_TEST_TMPDIR/log")" = "mytool x y" ]
  unset MYTOOL_STUB_DEBUG
  unstub mytool
}

@test "stub_repeated reuses a matching line for any number of calls" {
  stub_repeated mytool "a : echo A" "b : echo B"
  [ "$(mytool b)" = B ]
  [ "$(mytool a)" = A ]
  [ "$(mytool a)" = A ]
  unstub mytool
}
