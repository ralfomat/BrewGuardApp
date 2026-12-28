# Project status

**Android hotspot connection verified, full hardware acceptance pending.** The direct Wi-Fi test used BrewGuard firmware 0.5.1 (eaf3111) and the BrewGuardApp feature/mobile-admin branch. The initial Kotlin navigation sample remains in Git history. Firmware data and PCB sources were not replaced.

|Area|Implemented|Verification|
|---|---|---|
|Firmware|Shared mutations, named records, generation checks, enrollment, TLS listener, physical pairing, revocation, staged module updates|36 host tests, root modules cross-compiled|
|Mobile|Flutter Android and iOS targets, local vault, adaptive navigation, dashboard, ranking, costs, CRUD, resets, duration, saved devices, updates, German/English|Analyzer, 9 tests, debug APK, TLS simulator and a real Android hotspot connection|
|Build and handoff|Windows setup, iOS configuration, CI, provisioning and rollback instructions|Unsigned iOS and OSV jobs passed on 57650fc. The Windows CI fix awaits hosted verification.|

The controller deliberately suspends the listener while processing ordinary local selections and brewing. The UI shows last known data or offline during that time. mDNS here means automatic resolution of a known hostname on supported operating systems. There is no DNS-SD inventory, BLE management, timestamped history, live brewing telemetry, UF2 upload or unattended OTA. See [test evidence](TEST_RESULTS.md) and [release gates](TASKS.md).
