import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'services/rappels_service.dart';
import 'services/app_state.dart';
import 'data/depot_atelier.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/constants/app_colors.dart';
import 'screens/splash_screen.dart';
import 'widgets/jcoco_visuels.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  await RappelsService.initialiser();
  // Base locale : recharge stocks, lots, ateliers clients et ventes enregistrés.
  try {
    await AppState.instance.brancherDepot(await DepotAtelier.ouvrir());
  } catch (e) {
    debugPrint('Base locale indisponible, données de démonstration utilisées : $e');
  }
  runApp(const JCocoManagementApp());
}

class JCocoManagementApp extends StatelessWidget {
  const JCocoManagementApp({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = GoogleFonts.plusJakartaSansTextTheme(
      Theme.of(context).textTheme,
    );

    return MaterialApp(
      title: 'JCOCO Management APP',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.terracotta,
          primary: AppColors.terracotta,
          secondary: AppColors.indigo900,
          surface: const Color(0xFFFBF9F5),
        ),
        textTheme: textTheme,
        inputDecorationTheme: themeChampsJcoco(),
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: AppColors.terracotta,
          selectionHandleColor: AppColors.terracotta,
          selectionColor: Color(0x33A23E18),
        ),
        scaffoldBackgroundColor: const Color(0xFFFBF9F5),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFBF9F5),
          elevation: 0,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
