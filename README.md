# BrewGuard

Local coffee controller administration for Android and iOS. The Flutter app talks directly to a provisioned Pico 2 W over pinned TLS. The physical controller remains in charge of brewing. No cloud account is required.

**Hardware acceptance candidate.** Android debug build and host tests are described in [Test results](docs/TEST_RESULTS.md). The iOS build requires signing. Physical acceptance is pending.

## Pair a prepared BrewGuard 0.7.x

Install the app before joining the controller's offline Wi-Fi. Have the private Wi-Fi card, the underside label and the registered administrator tag ready. No computer, USB data connection or home router is needed for this setup.

1. Choose **Set up with QR code**. Power on BrewGuard. Use the phone's system camera to scan the private Wi-Fi card, or select the printed network and enter the password. Stay connected without internet.
2. Return to the app and scan the label on the underside. Check the displayed network name. Only scan the original label.
3. Present the administrator tag to the reader. Choose **Admin tools → Pair phone** on the controller. Enter the six-digit OLED code within 60 seconds. Check the synchronized dashboard.
4. Open **Device → Paired phones** and tap the current phone to name it. Use **Users → Add tag** to register a coffee drinker. To brew, use the physical reader and OK button. Refresh after the controller returns to Ready.

For builders, see [firmware migration and provisioning](docs/FIRMWARE_MIGRATION.md), [Android](docs/ANDROID_BUILD.md) and [iOS](docs/IOS_BUILD.md). Manual fingerprint entry remains available for existing installations and LAN setups.

## Backup and recovery

Under **Device**, create an encrypted backup, choose a unique 12–128 character password and save the .bgbackup file locally. Keep the password separately. There is no password recovery. A backup includes up to 256 RFID records, names, roles, counts and brew duration. It excludes paired phones, credentials, firmware and local display preferences.

Choose **Restore backup**, select the file and review the source, target and before/after totals. Confirm to replace all records and duration. Keep the phone nearby and do not scan a tag during the transfer. At least one existing physical administrator must remain an administrator. On a replacement unit register a shared admin first. Check current data after any interrupted commit before trying again.

## Direct hotspot

For manual setup on firmware 0.5.1 or later in access point mode, join the BrewGuard Wi-Fi on the phone and stay connected even if it reports no internet. Choose **Device → BrewGuard hotspot** for the prefilled 192.168.4.1 address. Use the certificate fingerprint and the code from **Admin tools → Pair phone** for first pairing. A previously paired phone can reconnect directly.

If pairing times out while the phone has a 192.168.4.x address, check whether a VPN routes 192.168.4.1 into the tunnel. Follow the VPN owner's local-network policy. BrewGuard respects system routing and never changes VPN settings. The Android app keeps the same credential store across in-place updates signed with the same key.

## Daily use

- **Home** shows current totals, administrators, top users and last successful refresh.
- **Statistics** ranks tags and shows their share of all current counts. Set a local euro price per cup under Device to see estimates. A reset or deletion changes these totals. There is no timestamped history.
- **Users** supports search by decimal ID or name, role changes, confirmed resets and removal. At least one administrator must remain.
- **Device** manages saved connections, addresses, local prices, revocation and signed firmware packages. Local removal leaves device authorization intact. Revoke a lost phone individually in **Paired phones**, or use **Revoke phones** on the controller to revoke all. The saved device menu also supports local aliases.

While the app is open, it checks the controller every 12 seconds and every two seconds while waiting for a tag. Automatic checks keep the screen and controls in place. Pull down or tap **Refresh** for a manual update.

## Update the controller

Save one `.bgfw` file on your phone. Connect to BrewGuard, wait for **Ready** and open **Device → Update firmware**. Verify the version, confirm and keep the app open until prompted. Power-cycle the controller, reconnect and check its version. Older controllers need a [one-time USB upgrade](docs/FIRMWARE_MIGRATION.md). The package preserves tags, counts, settings and paired phones.

Use Android app 0.7.1 build 6 or later. Some Android file providers change a local copy's extension to `.bin`. The app checks the package contents before previewing the version, and the controller checks the signature. Choose the original `.bgfw` file. The USB ZIP is for workshop setup.

## Try it without hardware

Keep the firmware checkout alongside this one as ../CafeTrack-. Install Python 3.12 with cryptography and Flutter 3.50.4. Run these commands from BrewGuardApp.

```powershell
flutter pub get --enforce-lockfile
flutter analyze
flutter test
dart run tool/smoke.dart
```

The smoke test starts a disposable Python TLS peer, exercises real RPC handlers and stops it. Pass a different simulator script path as the first argument if needed. For interactive simulation run `py -B ../CafeTrack-/tools/mobile/simulator.py` and pair with the printed lab fingerprint and code. Use 10.0.2.2 from the Android emulator or adb reverse as described in the Android guide. Simulated records exist only in the lab process.

## Engineering

[Architecture](docs/ARCHITECTURE.md) · [Control mapping](docs/FEATURE_MATRIX.md) · [Protocol](docs/API.md) · [Security](docs/SECURITY_MODEL.md) · [Hardware acceptance](docs/HARDWARE_TEST_PLAN.md) · [Project status](docs/PROJECT_STATUS.md) · [Handover](docs/SESSION_HANDOVER.md)
