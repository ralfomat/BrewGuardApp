# iOS

The source includes a Flutter Runner, local network usage description, device-only Keychain accessibility, app-scoped keychain entitlement, German and English locales and Cupertino navigation. Windows cannot build or sign this target.

On a Mac install Flutter 3.50.4, compatible Xcode with iOS platform support and CocoaPods where required by plugins. Run flutter doctor -v, flutter pub get --enforce-lockfile, flutter analyze, flutter test and flutter build ios --no-codesign. Open ios/Runner.xcworkspace. Confirm bundle identifier, deployment target and Signing & Capabilities with your own team. Keep signing credentials outside Git. Use flutter devices and flutter run -d DEVICE_ID for a simulator or paired developer-mode iPhone.

For simulator tests on the same Mac use python3 to run the firmware lab and connect to 127.0.0.1. A phone needs the real board on its LAN. Accept the local network prompt and allow camera access for QR setup. Verify denied permission, certificate rejection, offline recovery, Keychain access after reboot, revocation, VoiceOver and Dynamic Type. The [macOS CI job](https://github.com/ralfomat/BrewGuardApp/actions/runs/52181408180/job/161359565594) produced an unsigned Runner.app on commit 6fb5732.
