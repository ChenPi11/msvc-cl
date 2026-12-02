# Build and run the MSVC-compatibility tests under tests/.
#
# Usage:
#   make check                 # every available builder (mono msbuild, dotnet)
#   make check BUILDER=msbuild # mono msbuild only
#   make check BUILDER=dotnet  # dotnet msbuild only
#
# Each test-*.sh sources libtest.sh, which establishes VCTargetsPath and puts
# this tree at the front of PATH so the Microsoft.Cpp.* files plus
# cl.exe/link.exe are the ones under test.

TESTS := $(sort $(wildcard test-*.sh))

ifneq ($(BUILDER),)
ifneq ($(filter-out msbuild dotnet,$(BUILDER)),)
$(error unknown BUILDER: $(BUILDER) (use msbuild or dotnet))
endif
BUILDERS := $(BUILDER)
else
BUILDERS := $(if $(shell command -v msbuild 2>/dev/null),msbuild) \
            $(if $(shell command -v dotnet 2>/dev/null),dotnet)
endif

.PHONY: check

check:
	@builders='$(strip $(BUILDERS))'; \
	if [ -z "$$builders" ]; then \
	  echo 'neither msbuild nor dotnet was found in PATH' >&2; \
	  exit 2; \
	fi; \
	status=0; \
	for name in $$builders; do \
	  case $$name in \
	    msbuild) builder=msbuild ;; \
	    dotnet) builder='dotnet msbuild' ;; \
	  esac; \
	  for test in $(TESTS); do \
	    ./$$test "$$builder" || status=1; \
	  done; \
	done; \
	exit $$status
