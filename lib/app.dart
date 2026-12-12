import 'package:flutter/material.dart';

import 'core/app_controller.dart';
import 'services/notifications_service.dart';
import 'ui/adhan_screen.dart';
import 'ui/home_screen.dart';
import 'ui/placeholder_screen.dart';
import 'ui/qibla_screen.dart';
import 'ui/settings_screen.dart';
import 'ui/theme.dart';
import 'ui/widgets.dart';
import 'core/prayer_calculator.dart';

class MithabaApp extends StatefulWidget {
  const MithabaApp({super.key});

  @override
  State<MithabaApp> createState() => _MithabaAppState();
}

class _MithabaAppState extends State<MithabaApp> {
  final _navKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    adhanTrigger.addListener(_onAdhanTrigger);
  }

  void _onAdhanTrigger() {
    final name = adhanTrigger.value;
    if (name == null) return;
    adhanTrigger.value = null;
    final prayer = Prayer.values.firstWhere(
      (p) => p.name == name,
      orElse: () => Prayer.fajr,
    );
    _navKey.currentState?.push(MaterialPageRoute(
      builder: (_) => AdhanScreen(prayer: prayer),
    ));
  }

  @override
  void dispose() {
    adhanTrigger.removeListener(_onAdhanTrigger);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppController.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => MaterialApp(
        title: 'أذكار الصلاة',
        debugShowCheckedModeBanner: false,
        navigatorKey: _navKey,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
        ],
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: c.settings.themeMode,
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: MediaQuery.withClampedTextScaling(
            minScaleFactor: 0.9,
            maxScaleFactor: 1.15,
            child: child ?? const SizedBox(),
          ),
        ),
        home: const Shell(),
      ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  void _openSettings() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => const SettingsScreen(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onOpenSettings: _openSettings),
      const ComingSoonScreen(
        title: 'المصحف والقرآن الصوتي',
        note: 'المرحلة الثالثة — المصحف كامل مع تلاوات القراء (السيد سعيد، السلكاوي، ومكتبة mp3quran).',
        icon: Icons.menu_book_outlined,
      ),
      const QiblaScreen(),
      const ComingSoonScreen(
        title: 'الأذكار',
        note: 'المرحلة الثانية — أذكار الصباح والمساء والنوم والصلاة، من القرآن والسنة الصحيحة.',
        icon: Icons.blur_circular_outlined,
      ),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: IndexedStack(index: _index, children: pages),
            ),
            BottomNav(index: _index, onTap: (i) => setState(() => _index = i)),
          ],
        ),
      ),
    );
  }
}
