import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jcoco_management_app/screens/main_shell.dart';
import 'package:jcoco_management_app/services/app_state.dart';

/// Police réelle : la police carrée des tests, trop large, signale de faux débordements.
Future<void> chargerPolices() async {
  final dossier = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  Future<ByteData> lire(String f) async => ByteData.sublistView(await File('$dossier/$f').readAsBytes());
  final roboto = FontLoader('Roboto');
  for (final f in ['roboto-regular.ttf', 'roboto-bold.ttf', 'roboto-black.ttf']) {
    roboto.addFont(lire(f));
  }
  await roboto.load();
  await (FontLoader('MaterialIcons')..addFont(lire('materialicons-regular.otf'))).load();
}

void main() {
  setUpAll(chargerPolices);

  testWidgets('Stocks et Production s’affichent sur un téléphone étroit', (tester) async {
    await initializeDateFormatting('fr_FR');
    tester.view
      ..physicalSize = const Size(400, 3200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final etat = AppState.instance;
    await tester.pumpWidget(const MaterialApp(home: MainShell()));
    await tester.pump(const Duration(seconds: 1));

    etat.setActiveTab(1);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('Plus tard')); // visite guidée du premier lancement
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Toutes les tailles'), findsOneWidget);
    final avant = find.text('Coupon Prestige Bassam (6Y)').evaluate().length;
    await tester.tap(find.textContaining('4 yards : '));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Coupon Prestige Bassam (6Y)').evaluate().length, avant - 1);

    etat.setActiveTab(2);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Qualité du mois'), findsOneWidget);
    expect(find.text('Aucun contrôle ce mois-ci.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  });
}
