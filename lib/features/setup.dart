part of '../main.dart';

class _ScanLabel extends StatefulWidget {
  final String help, error, title;
  const _ScanLabel(this.title, this.help, this.error);
  @override
  State<_ScanLabel> createState() => _ScanLabelState();
}

class _ScanLabelState extends State<_ScanLabel> {
  bool done = false;
  bool invalid = false;

  void detect(BarcodeCapture capture) {
    if (!mounted || done || ModalRoute.of(context)?.isCurrent != true) return;
    for (final item in capture.barcodes) {
      if (item.format != BarcodeFormat.qrCode) continue;
      final pin = Device.readLabel(item.rawValue ?? '');
      if (pin != null) {
        done = true;
        Navigator.pop(context, pin);
        return;
      }
      if (!invalid) setState(() => invalid = true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: MobileScanner(
              onDetect: detect,
              errorBuilder: (_, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(widget.error),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              widget.help,
              style: TextStyle(
                color: invalid ? Theme.of(context).colorScheme.error : null,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

extension _Setup on _HomeState {
  Future<void> setup() async {
    if (!await form(t('1 / 3  ·  WLAN', '1 / 3  ·  Wi-Fi'), [
          const Icon(Icons.wifi_rounded, size: 42),
          Text(
            t(
              'Schalte BrewGuard ein. Scanne die separate WLAN-Karte mit der Handykamera oder wähle BrewGuard-… in den WLAN-Einstellungen.',
              'Power on BrewGuard. Use your phone camera to scan the separate Wi-Fi card or select BrewGuard-… in Wi-Fi settings.',
            ),
          ),
          Text(
            t(
              'Bleibe auch ohne Internet verbunden. Kehre hierher zurück und halte die Admin-Karte bereit.',
              'Stay connected without internet. Return here with your admin tag.',
            ),
          ),
        ], submit: t('Weiter', 'Continue')) ||
        !mounted) {
      return;
    }

    final pin = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => _ScanLabel(
          t('2 / 3  ·  Etikett', '2 / 3  ·  Label'),
          t(
            'Nur den QR-Code auf der Geräteunterseite scannen.',
            'Scan only the QR code on the underside of BrewGuard.',
          ),
          t(
            'Kamera nicht verfügbar. Kamerazugriff in den Einstellungen erlauben oder manuell koppeln.',
            'Camera unavailable. Allow camera access in settings or pair manually.',
          ),
        ),
      ),
    );
    if (pin == null || !mounted) {
      return;
    }
    final ssid = Device.ssid(pin);
    final saved = c.devices.where((d) => d.pin == pin).firstOrNull;
    if (saved != null) {
      final connected = await c.connect(saved.copy(host: Device.hotspotHost));
      if (!mounted) return;
      if (connected) {
        navigate(0);
        return;
      }
      if (c.error != 'auth') {
        toast(message(c.error));
        return;
      }
      if (!await confirm(
            t('Erneut koppeln?', 'Pair again?'),
            t(
              'Der gespeicherte Zugang wurde abgelehnt. Den lokalen Eintrag entfernen und neu koppeln?',
              'Saved access was denied. Remove the local entry and pair again?',
            ),
            t('Neu koppeln', 'Pair again'),
          ) ||
          !mounted) {
        return;
      }
      if (!await c.forget(saved, false)) {
        if (mounted) toast(message(c.error));
        return;
      }
    }
    String? retry;
    while (mounted) {
      var code = '';
      if (!await form(t('3 / 3  ·  Freigabe', '3 / 3  ·  Approval'), [
            Text(ssid, style: fonts.titleMedium),
            if (retry != null)
              Text(retry, style: TextStyle(color: colors.error)),
            Text(
              t(
                'Prüfe den WLAN-Namen. Lege die Admin-Karte auf und wähle am Gerät „Admin tools → Pair phone“.',
                'Check the Wi-Fi name. Present your admin tag and choose “Admin tools → Pair phone” on BrewGuard.',
              ),
            ),
            Text(
              t(
                'Gib die sechs Ziffern vom Display innerhalb von 60 Sekunden ein.',
                'Enter the six digits on the display within 60 seconds.',
              ),
            ),
            TextFormField(
              keyboardType: TextInputType.number,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              maxLength: 6,
              decoration: const InputDecoration(labelText: 'OLED Code'),
              validator: (v) =>
                  RegExp(r'^\d{6}$').hasMatch(v!) ? null : '000000',
              onSaved: (v) => code = v!,
            ),
          ], submit: t('Koppeln', 'Pair')) ||
          !mounted) {
        return;
      }
      final ok = await c.pair(Device.hotspotHost, pin, code);
      if (!mounted) return;
      if (ok || c.selected?.pin == pin) {
        navigate(0);
        toast(
          ok
              ? t('Gekoppelt und synchronisiert.', 'Paired and synced.')
              : t(
                  'Gekoppelt. Nach Rückkehr zum Startbildschirm aktualisieren.',
                  'Paired. Refresh once BrewGuard returns to Ready.',
                ),
        );
        return;
      }
      retry = message(c.error);
      if (c.error != 'auth') {
        toast(retry);
        return;
      }
    }
  }

  Widget get setupButton => FilledButton.icon(
    onPressed: c.busy ? null : setup,
    icon: const Icon(Icons.qr_code_scanner),
    label: Text(t('Mit QR-Code einrichten', 'Set up with QR code')),
  );
}
