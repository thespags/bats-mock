#!/usr/bin/env bats
# load.bash, and functions used from a plan.

bats_require_minimum_version 1.5.0

setup() {
  mkdir "$BATS_TEST_TMPDIR/lib"
  ln -s "${BATS_TEST_DIRNAME}/.." "$BATS_TEST_TMPDIR/lib/bats-mock"
  BATS_LIB_PATH="$BATS_TEST_TMPDIR/lib" bats_load_library bats-mock
}

@test "bats_load_library loads the library" {
  stub mytool "echo ok"
  [ "$(mytool)" = ok ]
  unstub mytool
}

@test "a plan can call an exported function" {
  fake() { echo "faked $*"; }
  export -f fake
  stub mytool 'fake "$@"'
  [ "$(mytool a b)" = "faked a b" ]
  unstub mytool
}
