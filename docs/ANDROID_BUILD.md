# Android

Use Flutter 3.50.4 stable, Dart 3.14.4, JDK 17 and Android SDK platform 36, Build Tools 36.0.0, NDK 28.2.13676358 and CMake 3.22.1. Install via Android Studio SDK Manager and review required licenses. Run flutter doctor -v. This checkout keeps generated Gradle launchers out of Git. Use Flutter commands from the app root.

This workstation has a project-specific toolchain. For a fresh PowerShell session here run

```powershell
$sdk = "$env:LOCALAPPDATA\BrewGuardSDK"
$env:JAVA_HOME = "$sdk\jdk"
$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
$env:Path = "$sdk\flutter\bin;$env:JAVA_HOME\bin;$env:ANDROID_HOME\platform-tools;$env:Path"
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build apk --debug
```

Output is build/app/outputs/flutter-apk/app-debug.apk. Use a developer device only. A release needs private signing configuration. There is no fallback release signing key.

Create an API 36 emulator in Device Manager and start it. Run flutter devices, then flutter run -d DEVICE_ID. For a phone enable USB debugging, approve your workstation, verify adb devices and select the phone ID. For simulation start the Python peer on the workstation. Use 10.0.2.2 from the emulator or `adb reverse tcp:8443 tcp:8443` and 127.0.0.1 from an attached device. Remove the mapping with `adb reverse --remove tcp:8443`. Physical Pico acceptance uses the same WLAN and real device fingerprint. Confirm backup exclusion, Keystore persistence, revocation and reinstall behavior on device.
