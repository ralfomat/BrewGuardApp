part of '../main.dart';

extension _Settings on _HomeState {
  Future<void> pair({Device? old, bool hotspot = false}) async {
    String host =
            old?.host ?? (hotspot ? Device.hotspotHost : 'brewguard.local'),
        pin = '',
        code = '';
    final isNew = old == null;
    if (!await form(t('Verbinden', 'Connect'), [
          if (hotspot)
            Text(
              t(
                'Mit dem BrewGuard-WLAN verbinden und auch ohne Internet verbunden bleiben. Bei aktivem VPN den lokalen Zugriff prüfen.',
                'Join the BrewGuard Wi-Fi and stay connected without internet. If using a VPN, check local network access.',
              ),
            ),
          TextFormField(
            initialValue: host,
            autocorrect: false,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: t('Hostname oder IP', 'Hostname or IP'),
            ),
            validator: (v) => v!.trim().isEmpty ? 'IP / .local' : null,
            onSaved: (v) => host = v!.trim(),
          ),
          if (isNew) ...[
            Text(
              t(
                'Manuelle Kopplung mit dem Geräte-Fingerabdruck. Am Gerät „Pair phone“ wählen.',
                'Manual setup with the device fingerprint. Select “Pair phone” on the device.',
              ),
            ),
            TextFormField(
              autocorrect: false,
              enableSuggestions: false,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'SHA-256'),
              validator: (v) =>
                  RegExp(r'^[0-9a-fA-F]{64}$')
                      .hasMatch(v!.replaceAll(RegExp(r'[:\s]'), ''))
                  ? null
                  : 'SHA-256',
              onSaved: (v) => pin = v!,
            ),
            TextFormField(
              keyboardType: TextInputType.number,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'OLED Code'),
              validator: (v) =>
                  RegExp(r'^\d{6}$').hasMatch(v!) ? null : '000000',
              onSaved: (v) => code = v!,
            ),
          ],
        ], submit: t('Verbinden', 'Connect')) ||
        !mounted) {
      return;
    }
    final ok = await (isNew
        ? c.pair(host, pin, code)
        : c.connect(old.copy(host: host)));
    if (mounted) {
      if (ok) {
        navigate(0);
      } else {
        toast(message(c.error));
      }
    }
  }

  Future<void> discover() async {
    try {
      final hosts = await InternetAddress.lookup(
        'brewguard.local',
        type: InternetAddressType.IPv4,
      ).timeout(const Duration(seconds: 3));
      if (hosts.isEmpty) {
        throw const Failure('offline');
      }
      if (mounted) {
        toast('brewguard.local · ${hosts.first.address}');
        await pair();
      }
    } catch (_) {
      if (mounted) {
        toast(
          t(
            'Kein Treffer. IP manuell eingeben.',
            'No match. Enter IP manually.',
          ),
        );
      }
    }
  }

  Future<void> price(Device d) async {
    var cents = d.price;
    if (await form(t('Preis pro Kaffee', 'Price per coffee'), [
          Text(
            t(
              'Lokale Schätzung für alle Zähler. 0 deaktiviert die Anzeige.',
              'Local estimate for all counters. Use 0 to hide.',
            ),
          ),
          TextFormField(
            initialValue: (d.price / 100).toStringAsFixed(2),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(suffixText: '€'),
            validator: (v) => RegExp(r'^\d{1,4}([.,]\d{1,2})?$').hasMatch(v!)
                ? null
                : '0 – 9999.99',
            onSaved: (v) =>
                cents = (double.parse(v!.replaceAll(',', '.')) * 100).round(),
          ),
        ]) &&
        mounted) {
      await run(c.price(cents));
    }
  }

  Future<void> upload(Snapshot s) async {
    final device = c.selected!;
    final FirmwarePackage package;
    try {
      final file = await openFile();
      if (file == null || !mounted) return;
      // Android may give a .bgfw document a .bin cache path. The path does
      // not identify the package. Check the header, layout and digest instead.
      if (await file.length() > FirmwarePackage.maxBytes) {
        throw const Failure('packageSize');
      }
      package = FirmwarePackage.parse(await file.readAsBytes());
    } on Failure catch (e) {
      if (mounted) toast(message(e.code));
      return;
    } catch (_) {
      if (mounted) toast(message('packageRead'));
      return;
    }
    if (!mounted || c.selected != device) return;
    if (!await confirm(
          t('Firmware übertragen?', 'Transfer firmware?'),
          '${device.name} · ${s.info["firmware"]} → ${package.version}\n'
          'Pico 2 W · ${(package.bytes.length / 1024).ceil()} KiB\n\n'
          '${t("App offen lassen, keine Karte auflegen. Der Pico prüft die Signatur. Nach der Bestätigung das Gerät aus- und wieder einschalten.", "Keep the app open and tags away. The Pico verifies the signature. After confirmation, power the controller off and on.")}',
          t('Übertragen', 'Transfer'),
        ) ||
        !mounted) {
      return;
    }
    await run(
      c.upload(package, device, s.revision),
      success: t(
        'Paket geprüft. BrewGuard jetzt neu starten.',
        'Package verified. Restart BrewGuard now.',
      ),
    );
  }

  Widget firmwareTile(Snapshot s) {
    final pending = s.info['pendingFirmware'];
    final supported = s.info['packageFormat'] == 1;
    final provisioned = s.info['updateKey'] == true;
    final available = supported && provisioned && pending == null;
    return ListTile(
      leading: const Icon(Icons.system_update_alt),
      title: Text(t('Firmware aktualisieren', 'Update firmware')),
      subtitle: Text(
        !supported
            ? t(
                'Zuerst Firmware ab 0.7.0 per USB installieren.',
                'First install firmware 0.7.0 or later via USB.',
              )
            : !provisioned
            ? t(
                'Prüfschlüssel per USB einrichten.',
                'Install the verification key via USB.',
              )
            : pending != null
            ? t(
                'Version $pending bereit. BrewGuard neu starten.',
                'Version $pending ready. Restart BrewGuard.',
              )
            : t(
                'Signiertes Paket wählen (.bgfw)',
                'Choose a signed package (.bgfw)',
              ),
      ),
      onTap: available && writable && enrollment == 'idle'
          ? () => upload(s)
          : null,
    );
  }

  Future<void> forget(Device d, bool revoke) async {
    final label = revoke
        ? t('Zugriff widerrufen', 'Revoke access')
        : t('Lokal entfernen', 'Forget locally');
    if (await confirm(
          label,
          revoke
              ? d.name
              : t(
                  'Der Zugang bleibt am Gerät gültig.',
                  'Access remains valid on the device.',
                ),
          label,
        ) &&
        mounted) {
      await run(c.forget(d, revoke), success: t('Entfernt', 'Removed'));
    }
  }

  List<Widget> settings() {
    final s = c.snapshot, d = c.selected;
    return [
      setupButton,
      const SizedBox(height: 12),
      panel([
        ListTile(
          leading: const Icon(Icons.wifi_tethering),
          title: Text(t('BrewGuard-Hotspot', 'BrewGuard hotspot')),
          subtitle: const Text(Device.hotspotHost),
          onTap: c.busy ? null : () => pair(hotspot: true),
        ),
        ListTile(
          leading: const Icon(Icons.radar),
          title: Text(t('Im WLAN suchen', 'Find on Wi-Fi')),
          subtitle: const Text('brewguard.local'),
          onTap: c.busy ? null : discover,
        ),
        ListTile(
          leading: const Icon(Icons.add_link),
          title: Text(t('Gerät koppeln', 'Pair device')),
          subtitle: Text(t('IP oder Hostname', 'IP or hostname')),
          onTap: c.busy ? null : () => pair(),
        ),
      ]),
      if (c.devices.isNotEmpty)
        title(t('Gespeicherte Geräte', 'Saved devices')),
      for (final item in c.devices)
        panel([
          ListTile(
            leading: Icon(
              item.pin == d?.pin ? Icons.check_circle_outline : Icons.wifi,
            ),
            title: Text(item.name),
            subtitle: Text(item.host),
            onTap: c.busy
                ? null
                : () async {
                    if (await c.connect(item) && mounted) {
                      navigate(0);
                    }
                  },
            trailing: PopupMenuButton<String>(
              enabled: !c.busy,
              onSelected: (v) => v == 'host'
                  ? pair(old: item)
                  : v == 'rename'
                  ? rename(item)
                  : forget(item, false),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'rename',
                  child: Text(t('Umbenennen', 'Rename')),
                ),
                PopupMenuItem(
                  value: 'host',
                  child: Text(t('Adresse ändern', 'Change address')),
                ),
                PopupMenuItem(
                  value: 'forget',
                  child: Text(t('Lokal entfernen', 'Forget locally')),
                ),
              ],
            ),
          ),
        ]),
      if (d != null) ...[
        title(d.name),
        panel([
          if (s != null)
            ListTile(
              leading: const Icon(Icons.developer_board),
              title: Text('Firmware ${s.info["firmware"]} · API 1'),
              subtitle: Text(
                'Sync ${s.synced.toLocal().toString().split(".").first}',
              ),
            ),
          ExpansionTile(
            // Separate the bool from the list's double scroll offset.
            key: PageStorageKey<String>('certificate-${d.pin}'),
            title: const Text('SHA-256'),
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: SelectableText(
                  d.pin,
                  key: PageStorageKey<String>('fingerprint-text-${d.pin}'),
                ),
              ),
            ],
          ),
          if (s != null)
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: Text(t('Brühzeit', 'Brew duration')),
              trailing: Text('${s.info["seconds"]} s'),
              onTap: writable ? () => duration(s) : null,
            ),
          ListTile(
            leading: const Icon(Icons.euro),
            title: Text(t('Preis pro Kaffee', 'Price per coffee')),
            trailing: Text(cost(1)),
            onTap: c.busy ? null : () => price(d),
          ),
          if (s != null) firmwareTile(s),
          ListTile(
            leading: const Icon(Icons.link_off),
            title: Text(t('Trennen', 'Disconnect')),
            onTap: c.busy ? null : c.disconnect,
          ),
          ListTile(
            leading: const Icon(Icons.no_accounts_outlined),
            title: Text(t('Zugriff widerrufen', 'Revoke access')),
            onTap: writable && enrollment == 'idle'
                ? () => forget(d, true)
                : null,
          ),
        ]),
        if (s != null) ...management(d, s),
      ],
      const Center(child: Text('BrewGuard 0.7.1 (6) · TLS · API 1')),
    ];
  }
}
