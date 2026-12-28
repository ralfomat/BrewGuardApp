part of '../main.dart';

extension _Dashboard on _HomeState {
  Widget banner(String label, String number, String detail) => Container(
    padding: const EdgeInsets.all(22),
    margin: const EdgeInsets.only(bottom: 16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(26),
      gradient: const LinearGradient(
        colors: [Color(0xff352019), Color(0xff75412b)],
        end: Alignment.bottomRight,
      ),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: fonts.labelLarge?.copyWith(
                  color: const Color(0xffffd6ae),
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  number,
                  style: fonts.displayMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -1,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(detail, style: const TextStyle(color: Colors.white)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        const CustomPaint(size: Size(86, 96), painter: CoffeeArt()),
      ],
    ),
  );

  List<Widget> welcome() => [
    banner(
      t('Lokale Verbindung', 'Local connection'),
      'BrewGuard',
      t('Dein Kaffee. Dein WLAN.', 'Your coffee. Your Wi-Fi.'),
    ),
    Text(
      t(
        'Öffne am Gerät mit der Admin-Karte „Admin tools → Pair phone“. Halte den USB-Fingerabdruck bereit.',
        'With the admin tag, open Admin tools → Pair phone. Have the USB fingerprint ready.',
      ),
    ),
    const SizedBox(height: 18),
    FilledButton.icon(
      onPressed: c.busy ? null : () => navigate(3),
      icon: const Icon(Icons.link),
      label: Text(t('Gerät verbinden', 'Connect device')),
    ),
  ];

  String cost(int cups) {
    final value = (cups * (c.selected?.price ?? 0) / 100).toStringAsFixed(2);
    return '${t(value.replaceAll(".", ","), value)} €';
  }

  List<Widget> dashboard(Snapshot s) {
    final info = s.info;
    final price = c.selected!.price;
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(s.synced));
    return [
      banner(
        t('Kaffees insgesamt', 'Total coffees'),
        s.total.toString(),
        price == 0
            ? t('Aktuelle Zähler', 'Current counters')
            : '≈ ${cost(s.total)}',
      ),
      panel([
        ListTile(
          leading: const Icon(Icons.people_outline_rounded),
          title: Text(t('Registrierte Karten', 'Registered tags')),
          subtitle: Text(
            info["admins"] == 1 ? "1 Admin" : '${info["admins"]} Admins',
          ),
          trailing: Text('${s.tags.length}', style: fonts.headlineSmall),
          onTap: () => navigate(2),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.timer_outlined),
          title: Text(t('Brühzeit', 'Brew duration')),
          trailing: Text('${info["seconds"]} s', style: fonts.titleLarge),
          onTap: writable ? () => duration(s) : null,
        ),
      ]),
      title(t('Meiste Kaffees', 'Top brewers')),
      panel([
        if (s.total == 0)
          ListTile(title: Text(t('Noch keine Kaffees', 'No coffees yet'))),
        for (final u in s.sorted('', false).where((u) => u.count > 0).take(3))
          rank(u, s.total),
        TextButton(
          onPressed: () => navigate(1),
          child: Text(t('Alle anzeigen', 'See all')),
        ),
      ]),
      Text(
        'Firmware ${info["firmware"]}  ·  Sync $time',
        style: fonts.bodySmall,
      ),
    ];
  }

  Widget rank(Tag u, int total) {
    final share = total == 0 ? 0.0 : u.count / total;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(u.label, style: fonts.titleSmall)),
              Text(
                '${u.count}  ·  ${(share * 100).toStringAsFixed(1).replaceAll(".", t(",", "."))} %',
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: share,
            minHeight: 7,
            borderRadius: BorderRadius.circular(8),
          ),
          if (c.selected!.price > 0)
            Align(
              alignment: Alignment.centerRight,
              child: Text('≈ ${cost(u.count)}'),
            ),
        ],
      ),
    );
  }
}

class CoffeeArt extends CustomPainter {
  const CoffeeArt();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(38, 48);
    canvas.rotate(-.43);
    final p = Paint()..color = const Color(0x44000000);
    canvas.drawCircle(const Offset(-3, 6), 40, p);
    canvas.drawCircle(Offset.zero, 39, p..color = const Color(0xffd69a6c));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(22, -6, 25, 12),
        const Radius.circular(6),
      ),
      p..color = const Color(0xffffe8cf),
    );
    canvas.drawCircle(Offset.zero, 30, p);
    canvas.drawCircle(Offset.zero, 25, p..color = const Color(0xffa6532b));
    canvas.drawCircle(Offset.zero, 22, p..color = const Color(0xffce8449));
    for (final i in [0, 1, 2]) {
      canvas.drawPath(
        Path()
          ..moveTo(0, 15 - i * 7.0)
          ..quadraticBezierTo(-30 + i * 7.0, -6 - i * 5.0, 0, -1 - i * 5.0)
          ..quadraticBezierTo(30 - i * 7.0, -6 - i * 5.0, 0, 15 - i * 7.0),
        p..color = const Color(0xffffe8cf),
      );
    }
  }

  @override
  bool shouldRepaint(CoffeeArt oldDelegate) => false;
}
