# Session handover

Phase 6, candidate ready for physical verification. Both sibling checkouts use feature/mobile-admin. Firmware base d670115, service and simulator bd74a72, validation f042dd7. App base 684b9ad, audit a850abf, client 5727d72, UI and platform configuration 853e63e. The following documentation commit records these implementation hashes. Run git status -sb and git log -4 --oneline in each before continuing. Check the actual remote refs independently. No default branch merge requested.

Read AGENTS.md locally, PROJECT_STATUS.md, TEST_RESULTS.md and TASKS.md. App code lives under lib/, android/ and ios/, with tests in test/ and tool/smoke.dart. Firmware changes are in main, admin, user_manager, mobile_api, wireless and module_update, tools/mobile, docs/MOBILE.md and tests/. Preserve all private provisioning files outside Git. Windows Flutter and JDK are in the user-local BrewGuardSDK directory. Use the environment commands in ANDROID_BUILD.md.

Last checkpoint passed 36 firmware checks, 13 MicroPython root module compiles, seven app checks, static analysis, cross-repository TLS smoke and debug APK signature verification. No hardware sign-off. The app deliberately pauses remote administration during physical use and does not infer a live brew or history. Individual module updates require trusted USB approval.

Next, use high reasoning for timing and security acceptance. Back up the actual board over trusted USB, disconnect the machine, confirm the official Pico 2 W build supports the required TLS server and randomness, then follow HARDWARE_TEST_PLAN.md. Use a Mac for the unsigned iOS build and real phones for platform storage. Update TEST_RESULTS.md with measured results and blockers before planning release.
