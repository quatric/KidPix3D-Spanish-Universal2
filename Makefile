# Universal 2 build of the ported frameworks into build/.
CC = clang
ARCHS = -arch arm64 -arch x86_64
CFLAGS = $(ARCHS) -mmacosx-version-min=11.0 -fno-objc-arc -fobjc-exceptions -Wall -O2 -g

FWDIR = build/Frameworks

all: $(FWDIR)/SMKFoundation.framework/Versions/A/SMKFoundation

$(FWDIR)/SMKFoundation.framework/Versions/A/SMKFoundation: src/SMKFoundation/SMKFoundation.m src/SMKFoundation/SMKFoundation.h
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -dynamiclib -framework Foundation \
		-install_name @rpath/SMKFoundation.framework/Versions/A/SMKFoundation \
		-o $@ src/SMKFoundation/SMKFoundation.m

clean:
	rm -rf build
