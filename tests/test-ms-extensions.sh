#!/usr/bin/env bash
#
# ms-extensions.sln: Microsoft-specific language syntax (__declspec, __int64,
# __pragma, calling conventions, thread-local storage) must compile and run.

# shellcheck source=libtest.sh
# shellcheck source-path=SCRIPTDIR
. "$(dirname "${BASH_SOURCE[0]}")/libtest.sh"

label="[$tag] ms-extensions Debug"
if build "$builder" ms-extensions ms-extensions.sln Debug; then
  output=$("$tests/ms-extensions/bin/x64/Debug/ms-extensions.exe" 2>&1)
  if [[ $output == *"extensions ok"* ]]; then
    ok "$label"
  else
    bad "$label (output: $output)"
  fi
else
  bad "$label (build)"
fi

exit "$failed"
