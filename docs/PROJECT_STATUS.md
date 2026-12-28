# Project status

**0.7.0 is ready for bench testing.** The app targets Android and iOS. The companion firmware targets Pico 2 W for wireless use. Download the app before joining the controller's offline Wi-Fi.

|Area|Implemented|Verification|
|---|---|---|
|First run|Separate Wi-Fi card, pinned QR profile, OLED approval, manual fallback|PDF decode, QR widget test, TLS simulator|
|Administration|Dashboard, statistics, CRUD, resets, duration, aliases, selective revocation, signed firmware packages|Host tests and simulator|
|Recovery|Encrypted data export, restore preview, staged transaction, startup replay, foreground watchdog|Host tests with simulated interruption|
|Build|0.7.0+3, English and German UI, camera permission, offline scanner|Local Android debug APK, analyzer and tests passed. Physical iPhone acceptance pending.|

The [earlier hosted checks](https://github.com/ralfomat/BrewGuardApp/actions/runs/52248428332) passed on 76220a6. The physical Android connection was verified on firmware 0.5.1. Repeat with the new binaries. See [test evidence](TEST_RESULTS.md) and [release gates](TASKS.md).

The controller suspends administration during physical use and brewing. The app shows cached values or offline during that time. No remote brewing, cloud account, timestamped history or unattended firmware updates.
