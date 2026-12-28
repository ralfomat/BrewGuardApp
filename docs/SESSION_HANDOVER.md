# Session handover

0.6.0 pairs the app branch feature/mobile-admin with the sibling firmware branch feature/direct-wifi. Check git status and recent commits on both before resuming. Keep the existing private provisioning directory outside Git. No device or production signing changes are needed for simulation.

Read PROJECT_STATUS.md, TEST_RESULTS.md and TASKS.md. App code lives under lib/, android/ and ios/, with tests in test/ and tool/smoke.dart. Use ANDROID_BUILD.md for Windows SDK setup. The sibling docs/MOBILE.md covers print tooling, authentication and service boot. Upgrade all firmware files together, including health.py and restore.py. Keep runtime files and the existing board identity.

The owner will handle hardware and endurance testing. Next run the updated iOS and dependency checks and record bench evidence using HARDWARE_TEST_PLAN.md. Check the watchdog and service boot with the machine disconnected. The previous Android hotspot test exposed VPN routing issues. Follow the VPN owner's local-network policy.
