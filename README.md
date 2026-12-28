# BrewGuard

Local coffee controller administration for Android and iOS. The Flutter app talks directly to a provisioned Pico 2 W over pinned TLS. The physical controller remains in charge of brewing. No cloud account is required.

**Hardware acceptance candidate.** Android debug build and host tests are described in [Test results](docs/TEST_RESULTS.md). The unsigned iOS build passed on GitHub Actions. Physical verification is pending.

## Pair your first device

1. Use [BrewGuard firmware](https://github.com/ralfomat/BrewGuard) 0.5.0 with mobile support. Start with the coffee machine disconnected. Preserve existing counters and register a physical administrator using the firmware Quick Start.
2. Follow [firmware migration and provisioning](docs/FIRMWARE_MIGRATION.md). Transfer the individual TLS identity and Wi-Fi settings over trusted USB. Keep the SHA-256 fingerprint available on the phone.
3. Build and install for [Android](docs/ANDROID_BUILD.md) or [iOS](docs/IOS_BUILD.md). Join the same secured LAN. In **Device → Pair device**, enter the fingerprint and the hostname or IPv4 address. **Find on Wi-Fi** resolves brewguard.local on supported networks.
4. Scan an administrator tag and select **Admin tools → Pair phone** on the controller. Enter the OLED code within 60 seconds. Confirm the displayed name, firmware, counters and brew duration. Change the time, then verify the value on the OLED.
5. In **Users → Add tag**, scan a new card when prompted, enter a name and confirm its role. To brew, use the physical reader and OK button. Pull down to refresh after the device returns to Ready. The phone cannot activate the relay.

## Direct hotspot

With firmware 0.5.1 in access point mode, join the BrewGuard Wi-Fi on the phone and stay connected even if it reports no internet. Choose **Device → BrewGuard hotspot** for the prefilled 192.168.4.1 address. Use the certificate fingerprint and the code from **Admin tools → Pair phone** for first pairing. A previously paired phone can reconnect directly.

If pairing times out while the phone has a 192.168.4.x address, check whether a VPN routes 192.168.4.1 into the tunnel. Follow the VPN owner's local-network policy. BrewGuard respects system routing and never changes VPN settings. The Android app keeps the same credential store across in-place updates signed with the same key.

## Daily use

- **Home** shows current totals, administrators, top users and last successful refresh.
- **Statistics** ranks tags and shows their share of all current counts. Set a local euro price per cup under Device to see estimates. A reset or deletion changes these totals. There is no timestamped history.
- **Users** supports search by decimal ID or name, role changes, confirmed resets and removal. At least one administrator must remain.
- **Device** manages saved connections, addresses, local prices, revocation and USB-approved module uploads. Local removal leaves device authorization intact. Use physical **Revoke phones** for a lost phone.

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
