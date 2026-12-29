import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoTabBar;
import 'package:material_ui/material_ui.dart';

import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:file_picker/file_picker.dart' show FilePicker;

import 'backup.dart';
import 'controller.dart';
import 'device.dart';
import 'transport.dart';

part 'features/dashboard.dart';
part 'features/administration.dart';
part 'features/settings.dart';
part 'features/setup.dart';
part 'features/management.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(BrewGuard(Controller(Repository(const PinnedTls()), KeyStore())));
}

class BrewGuard extends StatelessWidget {
  final Controller controller;
  const BrewGuard(this.controller, {super.key});
  ThemeData theme(Brightness b) {
    final dark = b == Brightness.dark;
    final colors = ColorScheme.fromSeed(
      seedColor: const Color(0xff985135),
      brightness: b,
      primary: dark ? const Color(0xffffb68c) : const Color(0xff894020),
      surface: dark ? const Color(0xff261f1b) : Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: dark
          ? const Color(0xff171412)
          : const Color(0xfff8f5f0),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      ),
      dividerTheme: DividerThemeData(
        color: colors.outlineVariant.withValues(alpha: .5),
        space: 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'BrewGuard',
    debugShowCheckedModeBanner: false,
    theme: theme(Brightness.light),
    darkTheme: theme(Brightness.dark),
    supportedLocales: const [Locale('de'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Home(controller),
  );
}

class Home extends StatefulWidget {
  final Controller controller;
  const Home(this.controller, {super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  Controller get c => widget.controller;
  int tab = 0;
  bool alpha = false;
  String query = '';
  Timer? timer;
  int ticks = 0;
  String t(String de, String en) =>
      Localizations.localeOf(context).languageCode == 'de' ? de : en;
  ColorScheme get colors => Theme.of(context).colorScheme;
  TextTheme get fonts => Theme.of(context).textTheme;
  bool get writable => c.online && !c.busy && c.snapshot?.info['busy'] == false;
  String get enrollment => c.snapshot?.info['enrollment'] ?? 'idle';

  @override
  void initState() {
    super.initState();
    c.init();
    timer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted ||
          c.busy ||
          c.selected == null ||
          ModalRoute.of(context)?.isCurrent != true ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      if (['identity', 'auth', 'version'].contains(c.error)) {
        return;
      }
      if (enrollment == 'waiting' || ++ticks >= 6) {
        ticks = 0;
        unawaited(c.poll());
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void changeQuery(String value) => setState(() => query = value);
  void chooseAlphabetical(bool value) => setState(() => alpha = value);
  void navigate(int i) => setState(() {
    tab = i;
    query = '';
    alpha = i == 2;
  });

  String message(String? key) => switch (key) {
    'backup' => t(
      'Backup oder Passwort ungültig. Datei und Speicherplatz prüfen.',
      'Invalid backup or password. Check the file and available storage.',
    ),
    'auth' => t(
      'Zugriff verweigert. Kopplung oder Code prüfen.',
      'Access denied. Check pairing or code.',
    ),
    'identity' => t(
      'Zertifikat oder Fingerabdruck ungültig.',
      'Certificate or fingerprint invalid.',
    ),
    'hotspotTimeout' => t(
      'Zeitüberschreitung bei 192.168.4.1. BrewGuard-WLAN und lokalen Zugriff im VPN prüfen.',
      '192.168.4.1 timed out. Check BrewGuard Wi-Fi and local access in your VPN.',
    ),
    'hotspotOffline' => t(
      'Hotspot nicht erreichbar. Mit BrewGuard verbunden bleiben, auch ohne Internet. VPN-Route prüfen.',
      'Hotspot unreachable. Stay connected to BrewGuard without internet. Check VPN routing.',
    ),
    'timeout' => t(
      'Zeitüberschreitung. Gerät wird erneut gesucht.',
      'Timed out. Reconnecting.',
    ),
    'version' => t('API-Version inkompatibel.', 'Incompatible API version.'),
    'offline' => t(
      'Gerät nicht erreichbar. WLAN und Adresse prüfen.',
      'Device unreachable. Check Wi-Fi and address.',
    ),
    'busy' => t(
      'Gerät belegt. Bitte kurz warten.',
      'Device busy. Please wait.',
    ),
    'conflict' => t(
      'Daten geändert. Aktualisieren und prüfen.',
      'Data changed. Refresh and review.',
    ),
    'last_admin' => t(
      'Mindestens eine bisherige Admin-Karte muss Admin bleiben.',
      'Keep at least one existing administrator tag.',
    ),
    'saved' => t(
      'Bereits gespeichert. Gerät auswählen.',
      'Already saved. Select the device.',
    ),
    'expired' => t('Zeit abgelaufen. Erneut scannen.', 'Expired. Scan again.'),
    'limited' => t(
      'Zu viele Versuche. 10 Sekunden warten.',
      'Too many attempts. Wait 10 seconds.',
    ),
    'capacity' => t('Gerätelimit erreicht.', 'Device limit reached.'),
    'packageRead' => t(
      'Datei konnte nicht gelesen werden. Speichere sie lokal und wähle sie erneut aus.',
      'Could not read the file. Save it on your phone and select it again.',
    ),
    'packageZip' => t(
      'ZIP-Datei ausgewählt. Für das Update per App die .bgfw-Datei wählen. Das USB-Archiv ist für die Erstinstallation.',
      'ZIP file selected. Choose the .bgfw file for an app update. The USB archive is for initial installation.',
    ),
    'packageSize' => t(
      'Das Firmware-Paket darf höchstens 512 KiB groß sein.',
      'The firmware package must be 512 KiB or smaller.',
    ),
    'package' => t(
      'Ungültiges Firmware-Paket. Wähle die vollständige .bgfw-Datei für den Pico 2 W.',
      'Invalid firmware package. Choose the complete .bgfw file for Pico 2 W.',
    ),
    'approval' => t(
      'Signatur ungültig oder Prüfschlüssel fehlt.',
      'Invalid signature or missing verification key.',
    ),
    'downgrade' => t('Ältere Firmware abgelehnt.', 'Older firmware rejected.'),
    'digest' => t(
      'Prüfsumme falsch. Paket erneut laden.',
      'Checksum mismatch. Download the package again.',
    ),
    'storage' => t('Gerätespeicher prüfen.', 'Check device storage.'),
    'name' || 'invalid' => t(
      'Eingaben und Daten prüfen.',
      'Check input and device data.',
    ),
    _ => t(
      'Vorgang fehlgeschlagen. Gerätestand prüfen.',
      'Operation failed. Verify device state.',
    ),
  };
  void toast(String text) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> run(Future<bool> action, {String? success}) async {
    final ok = await action;
    if (mounted) {
      toast(ok ? (success ?? t('Gespeichert', 'Saved')) : message(c.error));
    }
  }

  Widget panel(List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
  Widget title(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12, top: 4),
    child: Text(
      text,
      style: fonts.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
  Widget status() {
    final text = c.online
        ? t('Online', 'Online')
        : c.busy
        ? t('Verbinde…', 'Connecting…')
        : t('Offline', 'Offline');
    return Row(
      children: [
        Icon(Icons.coffee_rounded, color: colors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            c.selected?.name ?? 'BrewGuard',
            style: fonts.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        Icon(
          Icons.circle,
          size: 10,
          color: c.online ? const Color(0xff48916e) : colors.outline,
        ),
        const SizedBox(width: 6),
        Text(text),
        IconButton(
          onPressed: c.busy || c.selected == null ? null : c.refresh,
          tooltip: t('Aktualisieren', 'Refresh'),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: c,
    builder: (context, _) {
      final labels = [
        t('Übersicht', 'Home'),
        t('Statistik', 'Statistics'),
        t('Nutzer', 'Users'),
        t('Gerät', 'Device'),
      ];
      final icons = [
        Icons.space_dashboard_rounded,
        Icons.bar_chart_rounded,
        Icons.people_alt_rounded,
        Icons.tune_rounded,
      ];
      final s = c.snapshot;
      final items = <Widget>[
        status(),
        if (c.busy) LinearProgressIndicator(value: c.progress),
        if (c.progress != null)
          Text('${(c.progress! * 100).floor()} %', textAlign: TextAlign.end),
        const SizedBox(height: 12),
        Text(
          labels[tab],
          style: fonts.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -.8,
          ),
        ),
        const SizedBox(height: 18),
        if (c.error != null)
          panel([
            ListTile(
              leading: Icon(Icons.info_outline, color: colors.error),
              title: Text(message(c.error)),
              subtitle: s == null
                  ? null
                  : Text(t('Letzter bekannter Stand', 'Last known values')),
            ),
          ]),
        if (s?.info['busy'] == true) Text(message('busy')),
        if (tab == 3)
          ...settings()
        else if (s == null)
          ...welcome()
        else if (tab == 0)
          ...dashboard(s)
        else
          ...directory(s, tab == 2),
      ];
      return Scaffold(
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: RefreshIndicator.adaptive(
                onRefresh: () async {
                  if (c.selected != null) {
                    await c.refresh();
                  }
                },
                child: ListView(
                  key: PageStorageKey(tab),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
                  children: items,
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: Theme.of(context).platform == TargetPlatform.iOS
            ? CupertinoTabBar(
                currentIndex: tab,
                onTap: navigate,
                activeColor: colors.primary,
                items: [
                  for (var i = 0; i < 4; i++)
                    BottomNavigationBarItem(
                      icon: Icon(icons[i]),
                      label: labels[i],
                    ),
                ],
              )
            : NavigationBar(
                selectedIndex: tab,
                onDestinationSelected: navigate,
                destinations: [
                  for (var i = 0; i < 4; i++)
                    NavigationDestination(
                      icon: Icon(icons[i]),
                      label: labels[i],
                    ),
                ],
              ),
      );
    },
  );
}
