# shellcheck shell=bash

# Per-test directory where bats provides one, so that parallel tests and killed
# runs cannot see each other's plans.
BATS_MOCK_TMPDIR="${BATS_TEST_TMPDIR:-${BATS_FILE_TMPDIR:-$BATS_TMPDIR}}/bats-mock"
BATS_MOCK_BINDIR="${BATS_MOCK_TMPDIR}/bin"

# The library runs its own tools from here, so stubbing one cannot break it.
# Exported, and kept if already set, so it never includes a mock directory.
export BATS_MOCK_ORIG_PATH="${BATS_MOCK_ORIG_PATH:-$PATH}"

PATH="$BATS_MOCK_BINDIR:$PATH"

_bats_mock_tool() { PATH="${BATS_MOCK_ORIG_PATH:-$PATH}" "$@"; }

# Set to 0 to treat quotes in patterns as ordinary characters. Exported so that
# binstub sees it, including when a test changes it after loading.
export BATS_MOCK_QUOTED_PATTERNS="${BATS_MOCK_QUOTED_PATTERNS:-1}"

# Absolute, so the shim still resolves when this file is sourced by a relative path.
BATS_MOCK_LIBDIR="$(CDPATH='' cd -- "$(_bats_mock_tool dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# Variable name prefix for a program; binstub must derive it the same way.
_bats_mock_prefix() {
  local prefix
  prefix="$(printf '%s' "$1" | _bats_mock_tool tr a-z A-Z)"
  prefix="${prefix//[^A-Z0-9_]/_}"
  [[ $prefix != [0-9]* ]] || prefix="_$prefix"
  printf '%s' "$prefix"
}

stub() {
  local program="$1"
  local prefix
  prefix="$(_bats_mock_prefix "$program")"
  shift

  local plan_var="${prefix}_STUB_PLAN"
  local current="${!plan_var}"
  if [ -n "$current" ] && [ -e "$current" ] && [ "${current##*/}" != "${program}-stub-plan" ]; then
    current="${current##*/}"
    echo "stub: cannot stub '$program' while '${current%-stub-plan}' is stubbed: their names differ only in punctuation" >&2
    return 1
  fi

  export "${prefix}_STUB_PLAN"="${BATS_MOCK_TMPDIR}/${program}-stub-plan"
  export "${prefix}_STUB_RUN"="${BATS_MOCK_TMPDIR}/${program}-stub-run"
  export "${prefix}_STUB_END"=

  _bats_mock_tool mkdir -p "${BATS_MOCK_BINDIR}"
  _bats_mock_tool ln -sf "${BATS_MOCK_LIBDIR}/binstub" "${BATS_MOCK_BINDIR}/${program}"

  _bats_mock_tool touch "${BATS_MOCK_TMPDIR}/${program}-stub-plan"
  for arg in "$@"; do printf "%s\n" "$arg" >> "${BATS_MOCK_TMPDIR}/${program}-stub-plan"; done
}

stub_repeated() {
  local program="$1"
  local prefix
  prefix="$(_bats_mock_prefix "$program")"
  stub "$@" || return
  export "${prefix}_STUB_NOINDEX"=1
}

unstub() {
  local program="$1"
  local prefix
  prefix="$(_bats_mock_prefix "$program")"
  # Clean up where the stub was created, which differs from BATS_MOCK_TMPDIR for
  # a stub made in setup_file and removed in a test.
  local plan_var="${prefix}_STUB_PLAN"
  local dir="${BATS_MOCK_TMPDIR}"
  [ -z "${!plan_var}" ] || dir="${!plan_var%/*}"
  local path="${dir}/bin/${program}"

  export "${prefix}_STUB_END"=1

  local STATUS=0
  "$path" || STATUS="$?"

  _bats_mock_tool rm -f "$path"
  _bats_mock_tool rm -f "${dir}/${program}-stub-plan" "${dir}/${program}-stub-run" "${dir}/${program}-stub-run.errors"
  unset "${prefix}_STUB_NOINDEX"
  return "$STATUS"
}
