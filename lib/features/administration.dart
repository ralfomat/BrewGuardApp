part of '../main.dart';

extension _Administration on _HomeState {
  Future<bool> confirm(String heading, String body, String action) async =>
      await showAdaptiveDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog.adaptive(
          title: Text(heading),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('Abbrechen', 'Cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(action, style: TextStyle(color: colors.error)),
            ),
          ],
        ),
      ) ??
      false;

  Future<bool> form(
    String heading,
    List<Widget> children, {
    String? submit,
  }) async {
    final key = GlobalKey<FormState>();
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(heading),
            scrollable: true,
            content: Form(
              key: key,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final w in children)
                    Padding(padding: const EdgeInsets.only(top: 12), child: w),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(t('Abbrechen', 'Cancel')),
              ),
              FilledButton(
                onPressed: () {
                  if (key.currentState!.validate()) {
                    key.currentState!.save();
                    Navigator.pop(ctx, true);
                  }
                },
                child: Text(submit ?? t('Speichern', 'Save')),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> duration(Snapshot s) async {
    int seconds = s.info['seconds'];
    if (await form(t('Brühzeit', 'Brew duration'), [
          TextFormField(
            initialValue: '$seconds',
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: t('Sekunden', 'Seconds'),
              suffixText: 's',
            ),
            validator: (value) {
              final n = int.tryParse(value ?? '') ?? 0;
              return n < 1 || n > 255 ? '1 – 255' : null;
            },
            onSaved: (value) => seconds = int.parse(value!),
          ),
        ]) &&
        mounted) {
      await run(c.change('duration', {'seconds': seconds}, s.revision));
    }
  }

  Future<void> edit(Snapshot s, [Tag? u]) async {
    String name = u?.name ?? '', role = u?.role ?? 'user';
    final String id = u?.id ?? s.info['id'];
    if (await form(
          u == null
              ? t('Karte registrieren', 'Register tag')
              : t('Karte bearbeiten', 'Edit tag'),
          [
            Text('RFID $id'),
            TextFormField(
              initialValue: name,
              decoration: const InputDecoration(labelText: 'Name'),
              textCapitalization: TextCapitalization.words,
              validator: (v) => utf8.encode(v!.trim()).length > 64
                  ? t('Maximal 64 UTF-8-Bytes', 'Up to 64 UTF-8 bytes')
                  : null,
              onSaved: (v) => name = v!.trim(),
            ),
            DropdownButtonFormField<String>(
              initialValue: role,
              decoration: InputDecoration(labelText: t('Rolle', 'Role')),
              items: [
                DropdownMenuItem(
                  value: 'user',
                  child: Text(t('Nutzer', 'User')),
                ),
                const DropdownMenuItem(value: 'admin', child: Text('Admin')),
              ],
              onChanged: (v) => role = v!,
            ),
          ],
        ) &&
        mounted) {
      if (role != u?.role &&
          (role == 'admin' || u != null) &&
          !await confirm(
            t('Rolle ändern?', 'Change role?'),
            'RFID $id → $role',
            t('Bestätigen', 'Confirm'),
          )) {
        return;
      }
      if (mounted) {
        await run(
          c.change(u == null ? 'create' : 'edit', {
            'id': id,
            'name': name,
            'role': role,
          }, s.revision),
        );
      }
    }
  }

  Future<void> destructive(Snapshot s, String op, [Tag? u]) async {
    final action = op == 'delete'
        ? t('Löschen', 'Delete')
        : t('Zurücksetzen', 'Reset');
    final who = u == null
        ? '${s.tags.length} ${t("Karten", "tags")} · ${s.total} ☕'
        : '${u.label}\nRFID ${u.id} · ${u.count} ☕';
    if (await confirm('$action?', who, action) && mounted) {
      await run(
        c.change(op, {'confirm': true, if (u != null) 'id': u.id}, s.revision),
      );
    }
  }

  Widget enroll(Snapshot s) {
    if (enrollment == 'idle') {
      return FilledButton.icon(
        onPressed: !writable
            ? null
            : () => run(
                c.change('start', {}, s.revision),
                success: t('Karte auflegen', 'Present tag'),
              ),
        icon: const Icon(Icons.add),
        label: Text(t('Karte hinzufügen', 'Add tag')),
      );
    }
    final heading = switch (enrollment) {
      'ready' => t('Karte erkannt', 'Tag detected'),
      'duplicate' => t('Bereits registriert', 'Already registered'),
      _ => t('Karte am Leser auflegen', 'Present tag to the reader'),
    };
    return panel([
      ListTile(
        leading: const Icon(Icons.contactless_outlined),
        title: Text(heading),
        subtitle: Text(
          s.info['id'] ?? t('Zeitfenster 60 s', '60 second window'),
        ),
      ),
      if (enrollment == 'ready')
        FilledButton(
          onPressed: writable ? () => edit(s) : null,
          child: Text(t('Registrieren', 'Register')),
        ),
      TextButton(
        onPressed: writable
            ? () => run(
                c.change('cancel', {}, s.revision),
                success: t('Abgebrochen', 'Cancelled'),
              )
            : null,
        child: Text(t('Abbrechen', 'Cancel')),
      ),
    ]);
  }

  List<Widget> directory(Snapshot s, bool users) {
    final list = s.sorted(query, alpha);
    final enabled = writable && enrollment == 'idle';
    return [
      if (users) enroll(s),
      if (!users)
        banner(
          t('Kaffeeanteile', 'Coffee shares'),
          '${s.total}',
          t('Alle Karten', 'All tags'),
        ),
      const SizedBox(height: 12),
      TextField(
        key: ValueKey(tab),
        onChanged: changeQuery,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: t('Name oder RFID', 'Name or RFID'),
        ),
      ),
      Wrap(
        spacing: 8,
        children: [
          ChoiceChip(
            label: const Text('A – Z'),
            selected: alpha,
            onSelected: chooseAlphabetical,
          ),
          ChoiceChip(
            label: Text(t('Rangliste', 'Ranking')),
            selected: !alpha,
            onSelected: (v) => chooseAlphabetical(!v),
          ),
        ],
      ),
      const SizedBox(height: 10),
      if (list.isEmpty)
        Text(
          s.tags.isEmpty
              ? t('Noch keine Karten', 'No tags yet')
              : t('Keine Treffer', 'No matches'),
        ),
      if (list.isNotEmpty)
        panel([
          for (final u in list)
            if (!users)
              rank(u, s.total)
            else
              ListTile(
                onTap: enabled ? () => edit(s, u) : null,
                title: Text(u.label),
                subtitle: Text(
                  '${u.id}\n${u.role == 'admin' ? 'Admin' : t('Nutzer', 'User')} · ${u.count} ☕',
                ),
                trailing: PopupMenuButton<String>(
                  enabled: enabled,
                  onSelected: (v) {
                    if (v == 'edit') {
                      edit(s, u);
                    } else {
                      destructive(s, v, u);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(t('Bearbeiten', 'Edit')),
                    ),
                    PopupMenuItem(
                      value: 'reset',
                      child: Text(t('Zähler zurücksetzen', 'Reset counter')),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(t('Karte löschen', 'Delete tag')),
                    ),
                  ],
                ),
              ),
        ]),
      if (users)
        OutlinedButton(
          onPressed: enabled && s.tags.isNotEmpty
              ? () => destructive(s, 'resetAll')
              : null,
          child: Text(t('Alle Zähler zurücksetzen', 'Reset all counters')),
        ),
    ];
  }
}
