import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jcoco_management_app/screens/ateliers_clients.dart';
import 'package:jcoco_management_app/services/app_state.dart';

void main() {
  testWidgets('nouvel atelier : le total suit les adultes et les enfants', (tester) async {
    await initializeDateFormatting('fr_FR');
    tester.view
      ..physicalSize = const Size(360, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        body: Builder(builder: (c) => TextButton(onPressed: () => ouvrirFormulaireReservation(c, AppState()), child: const Text('Ouvrir'))),
      ),
    ));
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();

    String total() => tester.widget<Text>(find.textContaining('Total estimé')).data!.replaceAll(RegExp(r'[\u00a0\u202f]'), ' ');
    expect(total(), 'Total estimé : 20 000 F\n2 adultes');
    await tester.tap(find.byTooltip('Ajouter : Enfants'));
    await tester.pump();
    expect(total(), 'Total estimé : 25 000 F\n2 adultes et 1 enfant');
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Retirer : Adultes'));
      await tester.pump();
    }
    expect(total(), 'Total estimé : 5 000 F\n1 enfant');
    await tester.tap(find.byTooltip('Retirer : Enfants'), warnIfMissed: false);
    await tester.pump();
    expect(total(), contains('1 enfant'), reason: 'il reste au moins une personne');
    expect(tester.takeException(), isNull);
  });
}
