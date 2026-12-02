PREFIX ?= /usr/local

BINDIR  = $(PREFIX)/bin
DATADIR = $(PREFIX)/share/msvc

CPP_FILES = Microsoft.Cpp.Default.props Microsoft.Cpp.props Microsoft.Cpp.targets

.PHONY: all install

all:
	@:

install:
	install -d $(DESTDIR)$(BINDIR) $(DESTDIR)$(DATADIR)
	install -m 755 cl.exe $(DESTDIR)$(BINDIR)/cl.exe
	ln -sfn cl.exe $(DESTDIR)$(BINDIR)/cl
	ln -sfn cl.exe $(DESTDIR)$(BINDIR)/link.exe
	install -m 644 $(CPP_FILES) $(DESTDIR)$(DATADIR)

check:
	cd tests && $(MAKE) check
