import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/localization/app_localizations.dart';
import 'core/theme/movix_theme.dart';
import 'presentation/providers/app_providers.dart';
import 'presentation/screens/splash_screen.dart';

class MovixApp extends ConsumerWidget {
  const MovixApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return MaterialApp(
      title: 'MOVIX Video Player',
      debugShowCheckedModeBanner: false,
      theme: MovixTheme.darkTheme(),
      darkTheme: MovixTheme.darkTheme(),
      themeMode: ThemeMode.dark,
      locale: Locale(settings.localeCode),
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const SplashScreen(),
    );
  }
}
