import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/localization/strings.dart';
import '../core/services/ads.dart';
import '../core/theme/app_theme.dart';
import '../features/home/home_screen.dart';
import '../features/emi_calculator/calculator_screen.dart';
import '../features/loan_comparison/comparison_screen.dart';
import '../features/history/history_record.dart';
import '../features/history/history_screen.dart';
import '../features/loan_tracker/tracker_screen.dart';
import '../features/settings/settings_model.dart';
import '../features/settings/settings_screen.dart';

GoRouter createRouter() => GoRouter(
  routes: [
    ShellRoute(
      builder: (c, state, child) => AppShell(child: child),
      routes: [
        GoRoute(path: '/', builder: (c, s) => const HomeScreen()),
        GoRoute(
          path: '/calculators',
          builder: (c, s) => CatalogScreen(
            category: s.uri.queryParameters['category'] ?? 'All',
          ),
        ),
        GoRoute(path: '/tracker', builder: (c, s) => const TrackerScreen()),
        GoRoute(path: '/history', builder: (c, s) => const HistoryScreen()),
        GoRoute(path: '/settings', builder: (c, s) => const SettingsScreen()),
      ],
    ),
    GoRoute(
      path: '/favorites',
      builder: (c, s) => const HistoryScreen(favorites: true),
    ),
    GoRoute(
      path: '/calculator/:id',
      builder: (c, s) {
        final r = s.extra is HistoryRecord ? s.extra as HistoryRecord : null;
        final id = s.pathParameters['id']!;
        return id == 'comparison'
            ? ComparisonScreen(initial: r?.input, currency: r?.currency)
            : CalculatorScreen(
                id: id,
                initial: r?.input,
                currency: r?.currency,
              );
      },
    ),
    GoRoute(path: '/tracker/new', builder: (c, s) => const NewLoanScreen()),
    GoRoute(
      path: '/tracker/:id',
      builder: (c, s) => LoanDetailScreen(id: s.pathParameters['id']!),
    ),
  ],
  errorBuilder: (c, s) => Scaffold(
    appBar: AppBar(),
    body: Center(child: Text(c.tr('No matches'))),
  ),
);

class EmiMitraApp extends ConsumerStatefulWidget {
  const EmiMitraApp({super.key, this.services = true});
  final bool services;
  @override
  ConsumerState<EmiMitraApp> createState() => _EmiMitraAppState();
}

class _EmiMitraAppState extends ConsumerState<EmiMitraApp> {
  final router = createRouter();
  @override
  void initState() {
    super.initState();
    if (widget.services) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(AdService.instance.initialize());
        unawaited(syncReminders(ref));
      });
    }
  }

  @override
  void dispose() {
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp.router(
      title: 'EMI Mitra',
      debugShowCheckedModeBanner: false,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: settings.themeMode,
      locale: Locale(settings.language),
      supportedLocales: const [Locale('en'), Locale('hi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router,
    );
  }
}

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});
  final Widget child;
  static const destinations = [
    ('/', Icons.grid_view_rounded, 'Home'),
    ('/calculators', Icons.calculate_outlined, 'Calculators'),
    ('/tracker', Icons.account_balance_wallet_outlined, 'Loan Tracker'),
    ('/history', Icons.history_rounded, 'History'),
    ('/settings', Icons.tune_rounded, 'Settings'),
  ];
  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    final index = destinations.indexWhere((d) => d.$1 == path);
    return Scaffold(
      body: SafeArea(bottom: false, child: child),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index < 0 ? 0 : index,
        onDestinationSelected: (i) => context.go(destinations[i].$1),
        destinations: destinations
            .map(
              (d) => NavigationDestination(
                icon: Icon(d.$2),
                label: context.tr(d.$3),
              ),
            )
            .toList(),
      ),
    );
  }
}
