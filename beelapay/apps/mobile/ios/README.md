# iOS platform folder — known gap

Everything in this `ios/` folder that is plain text (`Info.plist`, `Podfile`,
`AppDelegate.swift`, `Runner.entitlements`, the launch-screen storyboard, the
`Flutter/*.xcconfig` files, and the app icon images) was hand-authored this
phase and faithfully follows the standard `flutter create` iOS template.

**What is deliberately missing: `Runner.xcodeproj/project.pbxproj`.**

Xcode's project file is a hybrid property-list/binary format with internal
object references (build phases, file UUIDs, group hierarchies) that Xcode
itself generates and keeps consistent. It is not meant to be hand-written,
and there is no toolchain in this environment to generate or validate one
(see the root README's "Outstanding decisions" and
`documentation/17_Mobile_App_Implementation.md` for why — in short, no
Xcode exists on Linux, and this sandbox's network policy blocks installing
the Flutter/Dart SDK that `flutter create` itself needs to run). Shipping a
hand-typed `.pbxproj` risked a corrupted or non-functional file that only
*looked* like a real Xcode project — exactly the "appears functional but
has no implementation" outcome the brief explicitly asked to avoid.

**To finish this folder** on a Mac with Xcode and the Flutter SDK installed:

```sh
cd apps/mobile
flutter create --platforms=ios .
```

This regenerates `Runner.xcodeproj` (and `Runner.xcworkspace`) from the
`pubspec.yaml` and the files already in this folder, which `flutter create`
preserves rather than overwrites when they already exist. Then run
`pod install` inside `ios/` (the `Podfile` above is already correct) and
open `Runner.xcworkspace` in Xcode to build and run.
