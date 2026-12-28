# Session handover

0.7.0 pairs feature/mobile-admin with the sibling firmware branch feature/firmware-packages. Check both worktrees. Keep provisioning and release keys outside Git. The simulator generates its own temporary release key.

Read PROJECT_STATUS.md, TEST_RESULTS.md and TASKS.md. App code lives under lib/, android/ and ios/, with tests in test/ and tool/smoke.dart. Use ANDROID_BUILD.md for Windows SDK setup. The sibling docs/MOBILE.md covers print tooling, authentication and service boot. For older controllers see [migration](FIRMWARE_MIGRATION.md). Keep runtime files and the existing board identity.

The owner will handle hardware and endurance testing. Next run the updated iOS and dependency checks and record bench evidence using HARDWARE_TEST_PLAN.md. Check the watchdog and service boot with the machine disconnected. The previous Android hotspot test exposed VPN routing issues. Follow the VPN owner's local-network policy.
