# Migration to 0.5.0

Use the sibling firmware branch feature/mobile-admin, tested from f042dd7. The detailed USB and recovery procedure lives in its docs/MOBILE.md. Back up the full filesystem privately, note the MicroPython build and verify a restorable copy of users.txt and brew_time.txt. Preserve uncommitted changes. Never erase flash as an upgrade step.

1. With the machine disconnected, stop the application and copy only firmware source and libraries to the Pico. Keep runtime files. Validate the existing card list, counts, privileges and duration locally.
2. Each decimal little-endian UID,count,role row gains an empty name in memory. Named rows append a fourth field v2: followed by lowercase hexadecimal UTF-8. Names are limited to 64 bytes, without edge whitespace, controls or bidi overrides. No history is reconstructed. LittleFS stages a temporary file before rename. Invalid or duplicate rows stop loading. Correct the data using the backup. A failed counter save after a finished pulse requires reconciliation.
3. Run `py -m pip install -U cryptography` then `py tools/mobile/provision.py "$HOME\BrewGuardPrivate"` from the firmware repo. Use private storage outside Git. Transfer device.der, device.key and wifi.json in that order over USB. Reboot and pair using the printed fingerprint. Never share keys or tokens. Delete insecure copies.
4. Compare the app list, totals, administrators and duration against the backup. Try a spare card with a Unicode name. Verify after restart and with Wi-Fi off.

To roll back, preserve the newest data, strip **only** the fourth field on a copy, verify every ID/count/role against the newest file, and install the compatible firmware and converted copy. Keep an unmodified backup with names.

### Sending a firmware module

Use a previously reviewed, self-contained update. From the firmware repo run `py tools/mobile/provision.py "$HOME\BrewGuardPrivate" --approve firmware/menu.py`. Copy the resulting approved.json to the board over trusted USB. Send the identical .py file via Device → Send firmware module. Check the result and restart manually. The grant binds the target filename, size and digest. At most 65536 bytes and one application module. Only menu, buttons, rfid_reader, admin, mobile_api, wireless, user_manager and main are accepted. Changes to line endings invalidate the digest. A power cut after consuming the grant can require new approval. Check active code via USB before repeating. Multi-module upgrades and UF2 remain USB-only. Use the private backup to recover bad code.
