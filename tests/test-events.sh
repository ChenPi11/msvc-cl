#!/usr/bin/env bash
#
# events.sln: PreBuildEvent, PreLinkEvent and PostBuildEvent use cmd syntax
# (quotes, %variables% and redirection).  The build must write the batch files
# to IntDir, run them with CmdExe, and leave the expected output behind.

# shellcheck source=libtest.sh
# shellcheck source-path=SCRIPTDIR
. "$(dirname "${BASH_SOURCE[0]}")/libtest.sh"

label="[$tag] events Debug"
if ! command -v cmd >/dev/null 2>&1; then
  skip_test "$label (cmd not found)"
elif build "$builder" events events.sln Debug; then
  output=$("$tests/events/bin/x64/Debug/events.exe" 2>&1)
  if [[ $output != *"events ok"* ]]; then
    bad "$label (output: $output)"
  elif [[ ! -f $tests/events/pre.txt ||
    ! -f $tests/events/prelink.txt ||
    ! -f $tests/events/post.txt ]]; then
    bad "$label (event output files missing)"
  elif ! grep -q 'pre-build' "$tests/events/pre.txt" ||
    ! grep -q 'cmd' "$tests/events/prelink.txt" ||
    ! grep -q "$tests/events" "$tests/events/post.txt"; then
    bad "$label (event output content)"
  elif [[ ! -f $tests/events/obj/x64/Debug/events.PreBuildEvent.cmd ||
    ! -f $tests/events/obj/x64/Debug/events.PreLinkEvent.cmd ||
    ! -f $tests/events/obj/x64/Debug/events.PostBuildEvent.cmd ]]; then
    bad "$label (batch files missing)"
  else
    ok "$label"
  fi
else
  bad "$label (build)"
fi

exit "$failed"
