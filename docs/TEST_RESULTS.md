# Verification record

Windows, Flutter 3.50.4, Dart 3.14.4, JDK 17, Android API 36, Python 3.12. Firmware f042dd7 and app 853e63e. Local commands executed for this checkpoint.

|Command|Observed result|
|---|---|
|Firmware: py -B -m unittest discover -s tests|36 passed including existing mechanical, relay and admin tests, migration and rollback, role protection, enrollment isolation, replay, revocation, tampered TLS record, partial frames, approved application module and digest mismatch|
|Firmware: mpy-cross v1.29.0 -o output.mpy firmware/FILE.py|All 13 root Python modules compiled individually to scratch storage. No board execution.|
|flutter pub get --enforce-lockfile|Resolved. Direct dependencies current in the local pub outdated check. Some SDK-bound transitive versions lag latest.|
|flutter analyze --no-pub|No issues|
|flutter test --no-pub -r expanded|7 passed including offline/credential state, stale requests, duration readback, stalled TLS, German setup, navigation, cancelled reset and Cupertino dark-mode widget|
|flutter test --no-pub tool/render.dart|Passed on Windows, inspected the lab dashboard rendering. Uses Windows Segoe UI for this optional preview.|
|dart run tool/smoke.dart|Passed real loopback TLS, wrong identity, missing auth, pairing, paging, duration, stale revision, scan/cancel, Unicode create and edit, reset, deletion, two-chunk approved fixture and revocation.|
|flutter build apk --debug --no-pub|Built build/app/outputs/flutter-apk/app-debug.apk|
|apksigner verify --verbose|Debug signature verified, APK Signature Scheme v2|
|git diff --check|Passed on both implementation branches|

No phone, configured Android emulator, Pico or Apple toolchain was available. No iOS compilation, runtime Keychain or Keystore verification, production signing, relay measurement, physical power cuts, LAN performance tests or hosted CI execution claimed. Lab timing and CPython/OpenSSL cannot validate MicroPython mbedTLS. See the subsequent CI results below. No complete security audit or safety certification.

## CI dependency check follow-up

On 6fb5732 the [macOS job](https://github.com/ralfomat/BrewGuardApp/actions/runs/52181408180/job/161359565594) passed seven tests and built an unsigned Runner.app. The [dependency job](https://github.com/ralfomat/BrewGuardApp/actions/runs/52181408180/job/161359565721) reported that GitHub Dependency Review was unavailable.

The dependency-review job now runs [OSV-Scanner v2.8.1](https://github.com/google/osv-scanner/releases/tag/v2.8.1) on pubspec.lock for pull requests and manual runs. It checks the entire locked Dart dependency set, including transitive dependencies. Findings at any severity or scanner failures fail the job. This does not cover native Gradle or Apple dependencies. Update the version and Linux amd64 SHA-256 together.

Local follow-up on Windows: verified both scanner binary checksums. The Windows scanner found 77 packages and no known vulnerabilities. A missing lockfile returned a nonzero exit code. actionlint 1.7.12 passed. Flutter analysis, all seven Flutter tests, the debug APK build and 36 sibling host tests passed again. The [hosted OSV job](https://github.com/ralfomat/BrewGuardApp/actions/runs/52181952661/job/161361279852) subsequently passed on 57650fc.

## Windows Kotlin cache follow-up

The [Windows job on 57650fc](https://github.com/ralfomat/BrewGuardApp/actions/runs/52181952661/job/161361279554) failed while closing incremental caches for file_selector_android. The runner used C: for Pub and D: for the checkout. The log did not include a nested cause. The Windows workflow now places Pub beside the checkout before dependency resolution and sets kotlin.incremental=false only for the CI APK build.

Local Windows verification used a fresh source export and an empty sibling Pub cache. The plugin resolved from that cache. actionlint, locked dependency resolution, Flutter analysis, seven app tests and 36 firmware checks passed. The debug APK built and its signature verified. The failing incremental mapping was absent after compilation. A new hosted Windows run remains pending.

## Android direct Wi-Fi and device tab

On a physical Pico 2 W running MicroPython 1.29.0 and BrewGuard 0.5.1, the Windows client resolved the pinned TLS identity over the AP and received the expected authentication error for an unauthenticated status request. During an initial Android pairing attempt no phone TCP connection arrived. Android reported a tunnel route for the BrewGuard app UID despite an active hotspot lease. After the operator paused the VPN, the route used Wi-Fi and the app synchronized. No automatic VPN exceptions were added.

Reproduced the device tab double-to-bool cast by scrolling, leaving and reopening the tab. A second regression involved the selectable text reading the expansion state as a scroll offset. Both now have separate keys. Flutter analysis, nine Flutter tests, the Dart/Python TLS smoke test, 42 sibling host tests, debug APK build and signature check passed. ADB installed the update in place on Android API 37. The installed APK hash matched the build. After cold start the dashboard showed Online, totals and firmware 0.5.1. The certificate field was visible in settings and the new process showed no Flutter type errors. No relay or user record mutations were part of the diagnostic tests. The new shortcut and error paths have automated coverage. iPhone validation is pending.

## 0.6.0 local acceptance candidate

- Windows, Flutter 3.50.4, Dart 3.14.4. Locked dependencies resolved. Static analysis clean, 14 tests passed including synthetic QR detection, OLED approval, encrypted round-trip, bad password, modified ciphertext, stale selection and dialog cancellation.
- Dart to Python loopback smoke passed with pinned TLS, alias updates, encrypted backup, restore readback and revocation. No physical relay.
- Android debug APK built and verified using apksigner (v2, build 2). iOS, on-device camera, OS file dialogs and hardware endurance are pending for this build.
- Companion suite passed 50 tests including rendered PDF decoding, restore failures at five rename boundaries, phone migration and watchdog progress. MicroPython cross-compile passed.
- Hosted checks for [76220a6](https://github.com/ralfomat/BrewGuardApp/actions/runs/52248428332) passed on Windows and macOS, with dependency scanning. These checks predate the new plugins.

## 0.7.0 package update

Windows local checks passed with Flutter analyze, 18 Flutter tests, a debug APK and apksigner verification. The Dart smoke test used pinned loopback TLS to send the companion firmware as one signed BGFW1 package with a disposable release key. It checked the pending version, backup restore and phone revocation. This simulator test does not boot a controller.

In build 4 the package uses one pinned TLS connection. The Dart transport and repository sent all 104,774 bytes in 35 frames to an isolated Pico 2 W over its own access point, with a temporary in-memory test authorization. Transfer and follow-up status took 9.35 seconds. The foreground watchdog remained active. After restart the new slot was active, GP22 was low and the 22 modules matched the package. User data, duration, pairings, Wi-Fi settings and device credentials matched the pre-update backup. Test both phone file pickers, endurance and interrupted power separately.

## 0.7.1 Android build 6

- Windows local checks passed with the locked dependencies, Flutter analysis, 30 tests, the pinned TLS simulator and 68 companion firmware tests. The Android debug APK has the same package name and signing certificate as build 4 and a higher version code.
- A simulated Android file selection reproduced the build 4 rejection with the signed 104,988-byte 0.7.1 package and a .bin cache path. The corrected picker previewed the same bytes with .bgfw, .bin and extensionless names. The test receiver got identical bytes after confirmation. Corruption, USB archives and read errors did not reach transfer.
- Delayed status reads kept the current scroll position and controls available. Tests covered coalescing, concurrent revisions, late responses after disconnect, authentication failure and recovery from timeout.
- Physical phone file selection, in-place installation and iOS build 6 are pending.
