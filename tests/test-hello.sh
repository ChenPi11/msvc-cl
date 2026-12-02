#!/usr/bin/env bash
#
# hello.sln/hello.vcxproj: build Debug and Release and check that each
# configuration is reflected in the program output; then verify that Clean
# removes both the binary and the intermediate directory.

# shellcheck source=libtest.sh
# shellcheck source-path=SCRIPTDIR
. "$(dirname "${BASH_SOURCE[0]}")/libtest.sh"

for config in Debug Release; do
  label="[$tag] hello $config"
  if ! build "$builder" hello hello.sln "$config"; then
    bad "$label (build)"
    continue
  fi
  output=$("$tests/hello/bin/x64/$config/hello.exe" 2>&1)
  if [[ $output == *"hello config=$config"* ]]; then
    ok "$label"
  else
    bad "$label (output: $output)"
  fi
done

label="[$tag] hello Clean"
if build "$builder" hello hello.sln Debug /t:Clean; then
  if [[ ! -e $tests/hello/bin/x64/Debug/hello.exe && ! -d $tests/hello/obj/x64/Debug ]]; then
    ok "$label"
  else
    bad "$label (Debug outputs still present)"
  fi
else
  bad "$label (build)"
fi

exit "$failed"
