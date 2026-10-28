# Universal 2 build of the ported frameworks into build/.
CC = clang
ARCHS = -arch arm64 -arch x86_64
CFLAGS = $(ARCHS) -mmacosx-version-min=11.0 -fno-objc-arc -fobjc-exceptions -Wall -O2 -g

FWDIR = build/Frameworks

all: build/libMHK.a $(FWDIR)/SMKFoundation.framework/Versions/A/SMKFoundation $(FWDIR)/SMKCoreAdditions.framework/Versions/D/SMKCoreAdditions $(FWDIR)/SMKCheckForUpdates.framework/Versions/B/SMKCheckForUpdates

$(FWDIR)/SMKFoundation.framework/Versions/A/SMKFoundation: src/SMKFoundation/SMKFoundation.m src/SMKFoundation/SMKFoundation.h
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -dynamiclib -framework Foundation \
		-install_name @rpath/SMKFoundation.framework/Versions/A/SMKFoundation \
		-o $@ src/SMKFoundation/SMKFoundation.m

$(FWDIR)/SMKCoreAdditions.framework/Versions/D/SMKCoreAdditions: src/SMKCoreAdditions/SMKCoreAdditions.mm src/SMKCoreAdditions/SMKCoreAdditions.h
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -std=c++11 -Wno-deprecated-declarations -dynamiclib -lc++ -framework Foundation -framework CoreFoundation -framework CoreServices \
		-install_name @rpath/SMKCoreAdditions.framework/Versions/D/SMKCoreAdditions \
		-o $@ src/SMKCoreAdditions/SMKCoreAdditions.mm

$(FWDIR)/SMKCheckForUpdates.framework/Versions/B/SMKCheckForUpdates: src/SMKCheckForUpdates/SMKCheckForUpdates.m src/SMKCheckForUpdates/SMKCheckForUpdates.h
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -dynamiclib -framework Foundation \
		-install_name @rpath/SMKCheckForUpdates.framework/Versions/B/SMKCheckForUpdates \
		-o $@ src/SMKCheckForUpdates/SMKCheckForUpdates.m

build/libMHK.a: src/MHK/MHK.c src/MHK/MHK.h src/MHK/MHKScript.c src/MHK/MHKScript.h src/MHK/MHKImage.m src/MHK/MHKImage.h src/MHK/MHKPlayer.m src/MHK/MHKPlayer.h
	@mkdir -p build/obj
	$(CC) $(CFLAGS) -c src/MHK/MHK.c -o build/obj/MHK.o
	$(CC) $(CFLAGS) -c src/MHK/MHKScript.c -o build/obj/MHKScript.o
	$(CC) $(CFLAGS) -c src/MHK/MHKImage.m -o build/obj/MHKImage.o
	$(CC) $(CFLAGS) -c src/MHK/MHKPlayer.m -o build/obj/MHKPlayer.o
	libtool -static -o $@ build/obj/MHK.o build/obj/MHKScript.o build/obj/MHKImage.o build/obj/MHKPlayer.o

clean:
	rm -rf build
