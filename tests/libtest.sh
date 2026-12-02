#!/usr/bin/env bash
#
# Shared environment and helpers for the tests under tests/.
#
# A test-*.sh script sources this file before doing anything else.  The builder
# command is the test script's first argument, so it is read here once:
#
#   tests/test-hello.sh "dotnet msbuild"
#
# VCTargetsPath points at this tree and its root is prepended to PATH, so the
# Microsoft.Cpp.* files plus cl.exe/link.exe are the ones under test.

set -u

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tests=$root/tests

export VCTargetsPath="$root/"
export PATH="$root:$PATH"

builder=${1:-}
if [[ -z $builder ]]; then
  printf 'usage: %s "<builder command>"\n' "$0" >&2
  exit 2
fi
tag=${builder// /-}

# Set by bad(); each test script exits with it so make check sees the failure.
failed=0

ok() { printf 'PASS %s\n' "$1"; }
bad() { printf 'FAIL %s\n' "$1"; failed=1; }
skip_test() { printf 'SKIP %s\n' "$1"; }

# build <builder> <test directory> <solution> <configuration> [msbuild args...]
build() {
  local builder=$1 dir=$2 sln=$3 config=$4 output
  shift 4
  output=$(cd "$tests/$dir" && $builder "$sln" /nologo /v:m \
    /p:Configuration="$config" /p:Platform=x64 "$@" 2>&1)
  local rc=$?
  if ((rc != 0)); then
    printf '%s\n' "$output" | tail -n 40
  fi
  return $rc
}
