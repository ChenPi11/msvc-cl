PREFIX ?= /usr/local

BINDIR  = $(PREFIX)/bin
DATADIR = $(PREFIX)/share/msvc

CPP_FILES = Microsoft.Cpp.Default.props Microsoft.Cpp.props Microsoft.Cpp.targets

.PHONY: all install

all:
	@:

install:
	install -d $(DESTDIR)$(BINDIR) $(DESTDIR)$(DATADIR)
	install -m 755 cl $(DESTDIR)$(BINDIR)/cl
	install -m 644 $(CPP_FILES) $(DESTDIR)$(DATADIR)
