import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../core/database/app_database.dart';
import '../core/theme/app_theme.dart';
import '../features/settings/settings_model.dart';
import 'app.dart';
import 'splash_screen.dart';

class StartupData {
  const StartupData(this.preferences, this.database);

  final SharedPreferences preferences;
  final AppDatabase database;

  static Future<StartupData> load() async {
    final preferences = await SharedPreferences.getInstance();
    final database = await AppDatabase.open();
    return StartupData(preferences, database);
  }
}

class AppBootstrap extends StatefulWidget {
  const AppBootstrap({
    super.key,
    this.initialize = StartupData.load,
    this.services = true,
  });

  final Future<StartupData> Function() initialize;
  final bool services;

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  late Future<StartupData> startup;

  @override
  void initState() {
    super.initState();
    startup = Future.sync(widget.initialize);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<StartupData>(
    future: startup,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.done &&
          snapshot.hasData) {
        final data = snapshot.requireData;
        return ProviderScope(
          overrides: [
            preferencesProvider.overrideWithValue(data.preferences),
            databaseProvider.overrideWithValue(data.database),
          ],
          child: EmiMitraApp(services: widget.services),
        );
      }
      return MaterialApp(
        title: appName,
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        supportedLocales: const [Locale('en'), Locale('hi')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: SplashScreen(
          // A storage failure never replaces the user's records with an empty DB.
          onRetry:
              snapshot.connectionState == ConnectionState.done &&
                  snapshot.hasError
              ? () {
                  final next = Future.sync(widget.initialize);
                  setState(() {
                    startup = next;
                  });
                }
              : null,
        ),
      );
    },
  );
}
