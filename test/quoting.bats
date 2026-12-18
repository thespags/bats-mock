#!/usr/bin/env bats
# shellcheck disable=SC1003,SC2016,SC2034,SC2164
# Quoted patterns.

bats_require_minimum_version 1.5.0

setup() {
  load test_helper
  load_stub_isolated
  cd "$BATS_TEST_TMPDIR"
}

check() { # plan-patterns, arguments...
  stub mytool "$1 : echo ok"
  shift
  run mytool "$@"
  [ "$output" = ok ]
  unstub mytool
}

reject() { # plan-patterns, arguments...
  stub mytool "$1 : echo ok"
  shift
  run -127 mytool "$@"
  run unstub mytool
}

@test "BATS_MOCK_QUOTED_PATTERNS=0 treats quotes as ordinary characters" {
  BATS_MOCK_QUOTED_PATTERNS=0
  reject "-c 'two words'" -c 'two words'
  reject '--json "number"' --json number
  check '--json "number"' --json '"number"'
}

@test "quoting can be switched per test, after loading" {
  BATS_MOCK_QUOTED_PATTERNS=0
  reject "'x'" x
  BATS_MOCK_QUOTED_PATTERNS=1
  check "'x'" x
}

@test "single and double quotes keep spaces in one argument" {
  check "-c 'two words'" -c 'two words'
  check '-c "two words"' -c 'two words'
  reject "-c 'two words'" -c two words
}

@test "quotes may start mid-word and nest the other kind" {
  check "--name='a b'" '--name=a b'
  check "\"it's here\"" "it's here"
  check "'say \"hi\"'" 'say "hi"'
  check '"say \"hi\""' 'say "hi"'
}

@test "backslash escapes a space or a quote" {
  check 'two\ words' 'two words'
  check 'it\'"'"'s' "it's"
}

@test "quoted glob characters are literal, unquoted ones still match" {
  check "'a*' b*" 'a*' bcd
  reject "'a*'" abc
  check "'Snapshots[*]'" 'Snapshots[*]'
}

@test "an empty quoted pattern matches an empty argument" {
  check "-m ''" -m ''
  reject "-m ''" -m x
}

@test "a quoted ' : ' belongs to the pattern, not the separator" {
  check "'a : b'" 'a : b'
}

@test "quotes that are part of the argument still match as written" {
  check '{"id":"x"}' '{"id":"x"}'
  check '--json "number"' --json '"number"'
  check '--json "number"' --json number
  check "don't" "don't"
}

@test "an unbalanced quote does not turn a plan into a catch-all" {
  reject "don't stop" other
  stub mytool "don't : echo it's"
  run -127 mytool other
  run unstub mytool
}

@test "an apostrophe does not swallow a ' : ' in the command" {
  stub mytool "don't : echo 'x : y'"
  run mytool "don't"
  [ "$output" = "x : y" ]
  unstub mytool
}

@test "nothing inside a pattern is evaluated" {
  check "'\$(touch pwned)'" '$(touch pwned)'
  check '"`touch pwned`"' '`touch pwned`'
  [ ! -e pwned ]
}

@test "the failure message shows the pattern as written" {
  stub mytool "-c 'two words' : true"
  run -127 mytool -c other
  run unstub mytool
  [ "${lines[1]}" = "  expected: -c 'two words'" ]
}
