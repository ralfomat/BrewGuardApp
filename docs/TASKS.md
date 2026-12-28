# Release queue

- [x] Audit both repositories and document protocol and trust boundaries.
- [x] Add compatible user names, shared service, phone pairing and TLS simulator.
- [x] Implement mobile administration, approved single-file transfer, host tests and Android debug build.
- [ ] Execute the disconnected [hardware matrix](HARDWARE_TEST_PLAN.md). Measure memory, TLS time, event latency, relay timing, cold boot, RF performance and filesystem recovery.
- [x] Verify Android dashboard sync and credential retention over the Pico 2 W hotspot after an in-place update.
- [ ] Complete Android acceptance and test iOS on macOS and iPhone. Check OS network prompts, storage, accessibility, German/English and revocation.
- [x] Confirm hosted Windows, macOS and OSV checks for 76220a6.
- [x] Add 0.6.0 QR onboarding, encrypted backups, restore, phone management and firmware watchdog.
- [ ] Run 0.6.0 hosted checks and review dependencies and signing before distribution. Keep all credentials external.
- [ ] Revisit DNS-SD browsing and trustworthy time-series storage only if hardware validation supports them.
