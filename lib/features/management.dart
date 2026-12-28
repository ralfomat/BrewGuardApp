part of '../main.dart';

extension _Management on _HomeState {
  Future<void> rename(Device d, {Json? phone, Snapshot? data}) async {
    String value = phone?['name'] ?? d.name;
    if (!await form(t('Umbenennen', 'Rename'), [
          TextFormField(
            initialValue: value,
            decoration: const InputDecoration(labelText: 'Name'),
            maxLength: 32,
            validator: (v) =>
                v!.trim().isEmpty || utf8.encode(v.trim()).length > 64
                ? t('1 bis 64 Bytes', '1 to 64 bytes')
                : null,
            onSaved: (v) => value = v!.trim(),
          ),
        ]) ||
        !mounted) {
      return;
    }
    await run(
      phone == null
          ? c.rename(d, value)
          : c.change('phoneName', {
              'phone': phone['id'],
              'name': value,
            }, data!.revision),
    );
  }

  Widget phoneTile(Device d, Snapshot s, Json p, bool enabled) {
    final String name = p['name'];
    final String id = p['id'];
    final current = p['current'] == true;
    final label = name.isEmpty ? t('Handy', 'Phone') : name;
    return ListTile(
      leading: Icon(current ? Icons.phonelink_lock : Icons.smartphone),
      title: Text(label),
      subtitle: Text(
        '${current ? t("Dieses Handy · ", "This phone · ") : ""}${id.substring(0, 8)}',
      ),
      onTap: enabled ? () => rename(d, phone: p, data: s) : null,
      trailing: current
          ? const Icon(Icons.edit_outlined)
          : IconButton(
              tooltip: t('Zugriff widerrufen', 'Revoke access'),
              icon: const Icon(Icons.person_remove_outlined),
              onPressed: !enabled
                  ? null
                  : () async {
                      if (await confirm(
                            t('Handy sperren?', 'Revoke phone?'),
                            '$label · ${id.substring(0, 8)}\n${t("Danach ist eine neue Kopplung nötig.", "Pairing will be required again.")}',
                            t('Widerrufen', 'Revoke'),
                          ) &&
                          mounted) {
                        await run(
                          c.change('removePhone', {
                            'phone': id,
                            'confirm': true,
                          }, s.revision),
                        );
                      }
                    },
            ),
    );
  }

  Future<String?> password(bool create) async {
    String secret = '';
    final ok = await form(t('Backup-Passwort', 'Backup password'), [
      if (create)
        Text(
          t(
            'Sichert Karten, Rollen, Zähler und Brühzeit. Bewahre das Passwort getrennt auf. Es lässt sich nicht zurücksetzen.',
            'Saves tags, roles, counts and brew duration. Keep the password separately. It cannot be reset.',
          ),
        ),
      TextFormField(
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(labelText: t('Passwort', 'Password')),
        onChanged: (v) => secret = v,
        validator: (v) => v!.length < 12 || v.length > 128 || v.trim().isEmpty
            ? t('12–128 Zeichen', '12–128 characters')
            : null,
      ),
      if (create)
        TextFormField(
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: t('Passwort wiederholen', 'Repeat password'),
          ),
          validator: (v) => v == secret
              ? null
              : t('Passwörter stimmen nicht überein', 'Passwords do not match'),
        ),
    ], submit: t('Weiter', 'Continue'));
    return ok ? secret : null;
  }

  Future<T> process<T>(Future<T> Function() task) async {
    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
    final nav = Navigator.of(context);
    unawaited(nav.push(route));
    try {
      return await task();
    } finally {
      if (route.isActive) nav.removeRoute(route);
    }
  }

  Future<void> exportData(Device d) async {
    try {
      final pass = await password(true);
      if (pass == null || !mounted || c.selected != d) return;
      if (!await c.refresh()) throw Failure(c.error ?? 'offline');
      if (!mounted || c.selected != d) return;
      final data = Backup.capture(d, c.snapshot!);
      final bytes = await process(() => data.encrypt(pass));
      if (!mounted) return;
      final date = data.created.toIso8601String().substring(0, 10);
      final file = await FilePicker.saveFile(
        fileName: '${Device.ssid(d.pin)}-$date.bgbackup',
        bytes: bytes,
      );
      if (file != null && mounted) {
        toast(t('Backup gespeichert', 'Backup saved'));
      }
    } on Failure catch (e) {
      if (mounted) toast(message(e.code));
    } catch (_) {
      if (mounted) toast(message('backup'));
    }
  }

  Future<void> importData(Device d) async {
    try {
      final file = await openFile();
      if (file == null || !mounted) return;
      if (await file.length() > Backup.maxBytes) throw const Failure('backup');
      if (!mounted) return;
      final pass = await password(false);
      if (pass == null || !mounted) return;
      final data = await process(
        () async => Backup.decrypt(await file.readAsBytes(), pass),
      );
      if (!mounted || c.selected != d) return;
      if (!await c.refresh()) throw Failure(c.error ?? 'offline');
      if (!mounted || c.selected != d) return;
      final s = c.snapshot!;
      if (!data.retainsAdmin(s)) throw const Failure('last_admin');
      final tags = data.tags.length;
      final total = data.tags.fold<int>(0, (n, u) => n + u.count);
      final admins = data.tags.where((u) => u.role == 'admin').length;
      final date = data.created.toLocal().toString().split('.').first;
      final preview = [
        '${Device.ssid(data.source)} · $date',
        '→ ${d.name} · ${Device.ssid(d.pin)}',
        if (d.pin != data.source)
          t('Achtung, anderes Gerät!', 'Warning, different device!'),
        '',
        '${t("Karten", "Tags")}   ${s.tags.length} → $tags',
        'Admins   ${s.info["admins"]} → $admins',
        '${t("Kaffees", "Coffees")}   ${s.total} → $total',
        '${t("Brühzeit", "Duration")}   ${s.info["seconds"]} → ${data.seconds} s',
        '',
        t(
          'Ersetzt alle Karten und Zähler. Kopplungen bleiben erhalten.',
          'Replaces all tags and counts. Pairings are kept.',
        ),
      ].join('\n');
      if (await confirm(
            t('Backup einspielen?', 'Restore backup?'),
            preview,
            t('Ersetzen', 'Replace'),
          ) &&
          mounted) {
        await run(
          c.restore(data, d, s.revision),
          success: t('Wiederhergestellt und geprüft', 'Restored and verified'),
        );
      }
    } on Failure catch (e) {
      if (mounted) toast(message(e.code));
    } catch (_) {
      if (mounted) toast(message('backup'));
    }
  }

  List<Widget> management(Device d, Snapshot s) {
    final enabled = writable && enrollment == 'idle';
    final phones = s.info['phones'] as List?;
    return [
      title(t('Datensicherung', 'Backup')),
      panel([
        ListTile(
          leading: const Icon(Icons.lock_outline),
          title: Text(t('Verschlüsselt sichern', 'Create encrypted backup')),
          subtitle: Text(
            t(
              'Bis zu 256 Karten und Brühzeit',
              'Up to 256 tags and brew duration',
            ),
          ),
          onTap: enabled && s.tags.length <= 256 ? () => exportData(d) : null,
        ),
        ListTile(
          leading: const Icon(Icons.restore),
          title: Text(t('Backup wiederherstellen', 'Restore backup')),
          subtitle: s.info['restoreLimit'] == null
              ? const Text('Firmware ≥ 0.6.0')
              : null,
          onTap: enabled && s.info['restoreLimit'] != null
              ? () => importData(d)
              : null,
        ),
      ]),
      if (phones != null) ...[
        title(
          '${t("Gekoppelte Handys", "Paired phones")} · ${phones.length}/8',
        ),
        panel([for (final p in phones) phoneTile(d, s, p, enabled)]),
      ],
    ];
  }
}
