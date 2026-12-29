# Acceptance gates

Keep the machine disconnected. Record Pico revision, MicroPython build, firmware hash, app version, phone/OS, WLAN, analyzer traces and measured free heap for each run. Stop on any unexpected relay transition or missing count. No gate below is signed off.

1. Verify Pico 2 W boot, GPIO22 low through startup, invalid data, I/O errors, Wi-Fi failure and reset. Check OLED, three keys, reader, held tags and release debounce. Exercise all admin actions and a 1 s, 30 s and 255 s pulse on the isolated output. Confirm relay off precedes persistence and status display.
2. Benchmark local response before and after enabling network, TLS handshake RAM and latency under repeated connections and partial frames. Monitor GC, count accuracy and reader cadence on a long soak. Verify network loss never blocks local brewing. Check underlying TLS build, entropy, ECDSA support and minimum negotiated TLS 1.2. Test the 5 s socket deadline.
3. Pair two physical phones. Reject incorrect fingerprint, expired certificate, wrong codes, fourth attempt, expired window and revoked phones after restart. Check local revocation without the app. Verify mDNS, IP fallback, DHCP change and reconnect. Inspect Android backup exclusions, iOS Keychain and logs.
4. Compare every pre-migration ID, role and count. Test non-ASCII names, duplicate and 10-byte UIDs. Exercise cancel, timeout, network loss and a second client during enrollment. No scan during enrollment may reach brewing. Change roles, preserve last admin and verify resets against concurrent local changes.
5. With expendable data, cut power during transfer, staging and the first trial. Check the original slot, user data and relay level. Reject a wrong signature, older version, bad digest and full storage. Repeat with a valid image, verify the reported firmware after restart and check USB recovery.
6. Build iOS on macOS, sign both test builds privately, check light/dark, German/English, large fonts, screen readers and offline UX. Run real device acceptance before connecting the intended low-voltage control input.

## 0.6.0 additions for owner acceptance

- Print at 100%, measure 64 × 30 mm, scan under indoor lighting, test permission denial and retry. Start from a clean install in airplane mode with Wi-Fi re-enabled. Join via the private card. Check wrong board, replaced label and revoked-phone re-pairing.
- Name two phones, revoke one and verify rejection after reboot. Test first migration from digest arrays. Export via the system picker, transfer the protected file to a second phone, reject a wrong password, then restore and verify roles, Unicode, counts and duration. Check that the existing phone list is unchanged.
- Test representative and maximum datasets, measure free heap, interrupt a transfer with a local tag and repeat with Wi-Fi loss. On expendable data, cut power at each commit stage. Confirm the old or the complete new state. Check full flash.
- On an isolated bench, verify Up + Down service boot and watchdog reset under a deliberate foreground stall. Measure output until reset, check no automatic restart of brewing, and confirm ordinary 255 s operation. Run the long soak and log resets, reconnects and count drift.
