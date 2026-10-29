# Kid Pix 3D ObjC classes: disposition

The i386 image has 71 ObjC classes (734 methods). Disposition of each, from names, ivars and selectors
(`analysis/objc-KidPix3D.json`); "ported" means rebuilt and tested here, "replaced" means the shell reaches the same
result another way, "dead" means the service or API no longer exists.

## Ported as classes
RVideoRecordingWindowController, RCountDownViewController, QTECaptureDeviceList (`KPVideoRecording`);
RHighlightButton (`KPHighlightButton`); RSlideShowFloatingWindowController (`KPSlideShowControls`);
RChooseFileDialogController (`KPChooseFileDialog`); RImportGraphicAccessoryViewController (`KPImportAccessory`);
RFrameCollectionView and RFrameItem (`KPFrameCollection`: grid layout, selection, title ordering); the Export, Import Sound, GarageBand and Save as Template accessories (`KPPanelAccessories`; the movie-type string and the dialog-type numbers are inferred).
None of the five dialogs is opened from a menu or slide show yet apart from Record Video.

RLimitedStringFormatter, RNumberTextFormatter, RLinkButton, RProgressIndicator and KPXMLBufferWriter (`KPControls`; the XML writer is plain Foundation, not libxml2).

RCGImageRep, RCGImageView, RSlideShowButtonCell, RFontPopUpButtonCell, KPMedia, KPMediaProvider, AUDevice/AUInputDevice/AUOutputDevice, GenericPlayer, SAGenericPlayer, AUInputDeviceFile (`KPMediaKit`; behaviour from the selector names and ivars, not the bodies).

RPrefPanelWindowController handlers and the RPreferences*Page registry (`KPPrefPanel`: every onChange handler stores its control's value under the control's tag, with the original's enable rules, the 31->30 transition index quirk and the interval clamp; the panel's UI is still the one in `main.m`; the update-check sheets are not ported since there is no updater).

RFontImageConsumer (`KPFontImageConsumer`: background font-name preview renderer; compiled, not yet exercised by a test).

## Replaced by existing shell code
- **Resource containers and chunks** (KPResource, KPResourceChunksGroup, KPMHKResourceContainer, KPArchiveResourceContainer,
  KPDirectoryResourceContainer, KPDirectoryResourceContainerReadingChunk, KPArchiveCompositeChunk/Key/Constructor,
  KPArchiveResourceChunk, KPMedia, KPMediaProvider): `src/MHK/MHK.c` (`MHKArchiveOpen*`, resource lookup by type and id).
- **Registry and slide parsers** (KPRegistryParserDelegate/Base, KPRegistrySubParserDelegate, KPParserDelegate, KPOverlay-,
  KPPathAnimation-, KPSlideOptions-, KPSlideParserDelegate, KPSlideShowRegistryParser, KPLightboardRegistryParser,
  KPXMLBufferWriter, KPSerialization*, KPiTunesImportImplementation): `src/App/KPSlideShow.m` (slide documents) and the
  MHK/registry reading in `KPConfig`/`MHKScript`; the exact `advanceType` strings are the open item in `docs/status.md`.
- **Preferences** (RPrefPanelWindowController, RPreferencesWindow, RPreferencesPage and the Drawing/General/Help/
  SlideShow/Update pages): `KPPreferences` and the Preferences panel in `main.m` (tags 101-407).
- **Window plumbing** (RCocoaWindowController, RCocoaModalWindow, RCocoaBorderlessWindow/ModalWindow,
  RCocoaOpenPanelController, RAccessoryViewController): AppKit's own NSWindow/NSOpenPanel accessory views.
- **Audio devices and players** (AUDevice, AUInputDevice, AUOutputDevice, AUInputDeviceFile, GenericPlayer, SAGenericPlayer):
  `KPSoundPlayer`, `KPVoice` (microphone), AVFoundation.
- **Small views and formatters** (RProgressIndicator, RCGImageView, RCGImageRep, RFontImageConsumer, RFontPopUpButtonCell,
  RLimitedStringFormatter, RNumberTextFormatter, RLinkButton, RSlideShowButtonCell, GLTextureName): AppKit controls and
  CGImage; the shell's own text fields need no formatter.

## Dead
RYouTubePublishWindowController (35 methods): YouTube's upload API this used was retired.

## Still to port
Nothing user-facing: RMovieFrameWindowController is ported as `KPMovieFramePicker` (the library loading, `loadLibraryBySpec:categories:`, is Carbon file glue; the picker takes items from the caller).
The five dialogs and this picker are not yet reachable from menus.
