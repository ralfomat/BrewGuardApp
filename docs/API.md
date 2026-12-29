# BrewGuard local API v1

TCP 8443, TLS server certificate pinned by SHA-256 of DER, one RPC per connection. The app supplies an empty trust store and checks the certificate fingerprint and validity dates before transmitting. Use TLS 1.2 or newer. Verify the negotiated version on the target build. MicroPython TLS capabilities vary. No HTTP, BLE or plaintext fallback.

Prefix each UTF-8 JSON object with its byte length as an unsigned big-endian 16-bit integer. Request limit 1536 bytes in the app (4608 for package frames on 0.7.0), reply limit 8192. One active socket with a five-second receive window for each frame. A successful intermediate package acknowledgement keeps the connection open for the next chunk or cancellation. Every other operation uses one connection per request. The app limits connection, flush and read phases individually to seven seconds. The request is a flat object with unique keys. Nested arrays and objects are rejected. Do not retry a write after losing a response. Read status first and let the operator decide.

### Example

Placeholders represent a random client credential and current revision. Never log the body.

```json
{"v":1,"op":"status","token":"<64 lowercase hex characters>"}
{"v":1,"ok":true,"rev":"<epoch>-2","data":{"name":"BrewGuard","firmware":"0.5.0","seconds":30,"count":1,"admins":1,"total":4,"busy":false,"enrollment":"idle","id":null}}
{"v":1,"op":"duration","token":"<token>","rev":"<epoch>-2","seconds":42}
{"v":1,"ok":true,"rev":"<epoch>-3","data":{}}
{"v":1,"ok":false,"error":"conflict"}
```

All calls use v=1, op and token. Other versions fail closed. Only pair and status omit rev. A revision combines a fresh boot epoch with a generation. Mutations, local sessions, scans and cancellations invalidate older revisions. Always obtain status before paging through users, discard incomplete snapshots on conflict. No write retries. An accepted mutation with a lost reply can have committed. Verify state by reading it back.

|Operation|Extra fields|Result or policy|
|---|---|---|
|pair|code as six decimal characters|Only during local pairing. The phone generates its own 32 random bytes, sends the hex token and stores it on success. Returns name.|
|status|none|See example. Enrollment is idle, waiting, ready or duplicate. Only its owner sees the scanned ID.|
|users|offset integer, starting at zero|items array with up to 8 rows of id, count, role and name. ID is decimal text, up to 80 bits.|
|start|none|Exclusive 60-second reader reservation. Poll status.|
|cancel|none|Owner or local OK releases scan.|
|create|id, name, role|Requires matching ready scan.|
|edit|id, name, role|Sets both fields. Roles are admin and user. Empty name restores UID display.|
|delete, reset|id, confirm=true|Remove record including count, or reset its count.|
|resetAll|confirm=true|Clear all counts.|
|duration|seconds integer 1–255|Read status to verify.|
|package|offset, total size, Base64 chunk, digest (SHA-256 of signed body in lowercase hex), confirm=true|Send 3072 bytes per request except the last. Use each reply's revision and next byte offset. Only the last reply sets pendingFirmware.|
|packageCancel|none|Discard the current phone's partial transfer. It also expires after 60 seconds of inactivity.|
|revoke|none|Forget the calling credential on the device.|

Success returns the new revision and data, empty unless stated. Errors include version, auth, limited, busy, conflict, duplicate, missing, expired, last_admin, confirmation, invalid, id, duration, name, role, capacity, approval, digest, storage and unknown. Bad TLS, too large or incomplete frames can close without reply. Only pairing can run without an existing credential. No user metadata is returned on errors. During local menus or relay operation the listener is closed except for explicit pairing. Unreachable does not mean brewing.

## 0.7.0 extensions to API v1

Check status for packageFormat=1, updateKey=true and pendingFirmware=null before transfer. Firmware accepts one BGFW1 image up to 512 KiB. No paths or raw Python modules are accepted. A pending version requires a physical restart. Refresh status after any lost acknowledgement. Additional errors include package and downgrade.

## 0.6.0 extensions to API v1

The AP QR profile is exactly `BREWGUARD:1:` and 64 uppercase hexadecimal digits of SHA-256 over DER. The app derives BrewGuard-XXXXXX from the first six digits and uses 192.168.4.1:8443. The label grants no access. Wi-Fi setup uses the separate private card and the system camera. The pairing RPC is unchanged.

Status adds restoreLimit and phones. Each phone exposes a 24-character opaque ID, name and current flag. The device saves token digests and hex-encoded UTF-8 aliases. Old arrays migrate on the next change.

|Operation|Extra fields|Behavior|
|---|---|---|
|phoneName|phone, name|Set alias, max 64 UTF-8 bytes|
|removePhone|phone, confirm=true|Remove another phone. Use revoke for self|
|restoreStart|count, seconds|Reserve single writer for 1–256 tags and 1–255 seconds|
|restoreRow|offset, id, name, role, count|Consecutive zero-based offset, decimal 80-bit UID, unique, count 0–2147483647|
|restoreCancel|none|Release own staging buffer|
|restoreCommit|confirm=true|Require complete data and an existing admin retained. Stage both files before publishing the commit marker|

Each request uses the previous response revision. Local use or 60 seconds of inactivity discards staging. Recovery finishes committed renames before startup reads. Verify a fresh snapshot after commit. Never repeat an uncertain commit automatically. No restore commands touch credentials or firmware.
