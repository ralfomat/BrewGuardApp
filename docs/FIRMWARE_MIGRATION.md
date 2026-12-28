# Upgrade to 0.7.0

## One-time workshop setup

On older controllers disconnect the machine, back up the entire Pico privately and verify the backup. Hold **Up + Down** during a cold start on 0.6.x for USB service. Extract the companion firmware's trusted `BrewGuard-0.7.0-USB.zip` at the device root, preserving folders and copying main.py last. This installs the loader, application, OLED library and release.pub. Keep users.txt, brew_time.txt, phones.json, wifi.json, device.der and device.key. Never copy a private signing key. Power-cycle, check the local counters and reconnect. For new boards provision a per-device identity and Wi-Fi separately using docs/MOBILE.md in the firmware repository.

## Update from a phone

Save the publisher's matching `.bgfw` on the phone before joining the controller's Wi-Fi. Back up the data, wait for **Ready**, remove all tags and open **Device → Update firmware**. Select the file and verify the target and version. Keep the app open until the restart prompt. A pending package is already staged. If the last acknowledgement is lost, refresh status before trying again. An interrupted transfer expires after 60 seconds. Start a fresh transfer from the beginning.

Power-cycle the controller manually and reconnect. Verify the active version, counts, duration and phone list. A failed trial falls back on the next boot. If startup stalls before the watchdog starts, power-cycle again. A fault after promotion needs a signed repair or USB service. Never reset flash as an upgrade step. For service with slots already in use see the companion docs/MOBILE.md.
