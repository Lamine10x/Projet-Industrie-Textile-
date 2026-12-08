import 'package:flutter/material.dart';
import 'data/ouverture_depot.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'services/rappels_service.dart';
import 'services/app_state.dart';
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
    await AppState.instance.brancherDepot(await ouvrirDepotLocal());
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
      title: 'JCOCO APP',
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
          scrolledUnderElevation: 0,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          titleTextStyle: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, color: AppColors.primary, fontSize: 19),
          contentTextStyle: textTheme.bodyMedium?.copyWith(fontSize: 14, height: 1.4, color: AppColors.onSurface),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Color(0xFFFBF9F5),
          surfaceTintColor: Colors.transparent,
          showDragHandle: false,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
        ),
        tooltipTheme: TooltipThemeData(
          decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(color: Colors.white, fontSize: 13),
        ),
        pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        }),
      ),
      home: const SplashScreen(),
    );
  }
}
