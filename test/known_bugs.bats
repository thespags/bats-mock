#!/usr/bin/env bats
# Defects. Skipped by default; run with KNOWN_BUGS=1.

setup() {
  load test_helper
  load_stub_isolated
}

@test "#7 an argument containing [*] matches the identical pattern" {
  known_bug "#7, PR 8"
  stub mytool 'Snapshots[*] : echo ok'
  run mytool 'Snapshots[*]'
  [ "$output" = ok ]
}

@test "#18 a quoted pattern containing spaces matches one argument" {
  known_bug "#60, PR 18"
  stub mytool "-c 'two words' : echo ok"
  run mytool -c 'two words'
  [ "$output" = ok ]
  unstub mytool
}

@test "#17 concurrent calls each consume their own plan line" {
  known_bug "#17"
  cd "$BATS_TEST_TMPDIR"
  stub mytool "sleep 0.3; echo 1" "sleep 0.3; echo 2" "sleep 0.3; echo 3"
  mytool >>out & mytool >>out & mytool >>out &
  wait
  [ "$(sort out | tr '\n' ' ')" = "1 2 3 " ]
}

@test "stub after stub_repeated is strict again" {
  known_bug "STUB_NOINDEX is never unset"
  stub_repeated mytool "echo r"
  mytool
  unstub mytool
  stub mytool "echo once"
  mytool
  run mytool
  [ "$status" -ne 0 ]
}

@test "stub_repeated fails unstub after an unmatched call" {
  known_bug "mismatches are not recorded in repeated mode"
  stub_repeated mytool "a : echo A"
  mytool a
  run mytool zzz
  run unstub mytool
  [ "$status" -ne 0 ]
}

@test "a catch-all line does not inherit patterns from the line before" {
  known_bug "patterns is not reset per line"
  stub_repeated mytool "a : echo A" "echo fallback"
  run mytool zzz
  [ "$output" = fallback ]
}

@test "an exported 'patterns' variable does not affect matching" {
  known_bug "patterns is not reset per line"
  export patterns=nope
  stub mytool "echo ok"
  run mytool x
  [ "$output" = ok ]
}

@test "a program name containing a dot can be stubbed" {
  known_bug "name becomes an invalid variable name"
  stub my.tool "echo ok"
  [ "$(my.tool)" = ok ]
}

@test "a multi-line command is one plan entry" {
  known_bug "plan is split on newlines"
  stub mytool $'echo one\necho two'
  run mytool
  [ "$output" = $'one\ntwo' ]
  unstub mytool
}

@test "sourcing stub.bash by a relative path creates a working shim" {
  known_bug "symlink target is relative to the wrong directory"
  run bash -c 'cd "$1" && BATS_TMPDIR="$2" && source ./stub.bash && stub mytool "echo ok" && mytool' \
    _ "$BATS_TEST_DIRNAME/.." "$BATS_TEST_TMPDIR/rel"
  [ "$output" = ok ]
}

@test "leftover plan from a killed run is not replayed" {
  known_bug "PR 56: plan file is appended to"
  echo "echo stale" >"$BATS_MOCK_TMPDIR/mytool-stub-plan"
  stub mytool "echo fresh"
  [ "$(mytool)" = fresh ]
}
