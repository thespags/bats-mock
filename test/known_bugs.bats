#!/usr/bin/env bats
# Defects. Skipped by default; run with KNOWN_BUGS=1.

setup() {
  load test_helper
  load_stub_isolated
}

@test "#17 concurrent calls each consume their own plan line" {
  known_bug "#17"
  cd "$BATS_TEST_TMPDIR"
  stub mytool "sleep 0.3; echo 1" "sleep 0.3; echo 2" "sleep 0.3; echo 3"
  mytool >>out &
  mytool >>out &
  mytool >>out &
  wait
  [ "$(sort out | tr '\n' ' ')" = "1 2 3 " ]
}

@test "a multi-line command is one plan entry" {
  known_bug "plan is split on newlines"
  stub mytool $'echo one\necho two'
  run mytool
  [ "$output" = $'one\ntwo' ]
  unstub mytool
}
