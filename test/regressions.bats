#!/usr/bin/env bats
# shellcheck disable=SC2016,SC2034,SC2164
# Fixed defects, and the failure messages of unstub.

bats_require_minimum_version 1.5.0

setup() {
  load test_helper
  load_stub_isolated
  cd "$BATS_TEST_TMPDIR"
}

@test "#7 an argument containing [*] matches the identical pattern" {
  stub mytool 'Snapshots[*] : echo ok'
  run mytool 'Snapshots[*]'
  [ "$output" = ok ]
}

@test "stub after stub_repeated is strict again" {
  stub_repeated mytool "echo r"
  mytool
  unstub mytool
  stub mytool "echo once"
  mytool
  run -127 mytool
}

@test "stub_repeated fails unstub after an unmatched call" {
  stub_repeated mytool "a : echo A"
  mytool a
  run -127 mytool zzz
  run unstub mytool
  [ "$status" -ne 0 ]
}

@test "a catch-all line does not inherit patterns from the line before" {
  stub_repeated mytool "a : echo A" "echo fallback"
  run mytool zzz
  [ "$output" = fallback ]
}

@test "an exported 'patterns' variable does not affect matching" {
  export patterns=nope
  stub mytool "echo ok"
  run mytool x
  [ "$output" = ok ]
}

@test "a program name containing a dot can be stubbed" {
  stub my.tool "echo ok"
  [ "$(my.tool)" = ok ]
}

@test "sourcing stub.bash by a relative path creates a working shim" {
  run bash -c 'cd "$1" && BATS_TMPDIR="$2" && source ./stub.bash && stub mytool "echo ok" && mytool' \
    _ "$BATS_TEST_DIRNAME/.." "$BATS_TEST_TMPDIR/rel"
  [ "$output" = ok ]
}

@test "a plan left in BATS_TMPDIR by a killed run is not replayed" {
  mkdir -p shared
  echo "echo stale" >shared/mytool-stub-plan
  BATS_TMPDIR="$PWD/shared"
  load "${BATS_TEST_DIRNAME}/../stub"
  stub mytool "echo fresh"
  [ "$(mytool)" = fresh ]
  unstub mytool
}

@test "unstub does not run the commands of unconsumed plan lines" {
  stub mytool "touch ran"
  run unstub mytool
  [ "$status" -eq 1 ]
  [ ! -e ran ]
}

@test "unstub lists missing invocations" {
  stub mytool "a : true" "b c : true"
  mytool a
  run unstub mytool
  [ "$status" -eq 1 ]
  [ "${lines[0]}" = "mytool: expected 2 invocations, got 1" ]
  [ "${lines[1]}" = "  missing 2: b c : true" ]
}

@test "unstub reports a mismatch that the code under test swallowed" {
  stub mytool "expected : true"
  if mytool 'two words' 2>/dev/null; then false; fi
  run unstub mytool
  [ "$status" -eq 1 ]
  [ "${lines[0]}" = "mytool: invocation 1 did not match" ]
  [ "${lines[1]}" = "  expected: expected" ]
  [ "${lines[2]}" = '  got:      "two words"' ]
}

@test "unstub reports extra invocations" {
  stub mytool "true"
  mytool
  run -127 mytool extra
  run unstub mytool
  [ "$status" -eq 1 ]
  [ "$output" = "mytool: unexpected invocation 2 (plan has 1): extra" ]
}
