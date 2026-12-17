import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jcoco_management_app/core/constants/paiement_config.dart';
import 'package:jcoco_management_app/screens/paiement_mobile_sheet.dart';
import 'package:jcoco_management_app/services/app_state.dart';

void main() {
  String? resultat;
  var ferme = false;

  tearDown(() {
    PaiementConfig.orangeMoneyNumero = '';
    AppState.instance.ventes.clear();
  });

  Future<void> ouvrir(WidgetTester tester, String mode, {String telClient = ''}) async {
    tester.view
      ..physicalSize = const Size(400, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    resultat = null;
    ferme = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              resultat = await showPaiementMobileSheet(context, mode: mode, montant: 35000, telClient: telClient);
              ferme = true;
            },
            child: const Text('payer'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('payer'));
    await tester.pumpAndSettle();
  }

  Future<void> coller(WidgetTester tester, String sms) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (appel) async => appel.method == 'Clipboard.getData' ? {'text': sms} : null,
    );
    await tester.tap(find.text('Coller le SMS de confirmation'));
    await tester.pumpAndSettle();
  }

  testWidgets('Orange Money : pas de validation sans référence, puis SMS collé', (tester) async {
    PaiementConfig.orangeMoneyNumero = '07 00 00 00 00';
    await ouvrir(tester, 'orange', telClient: '07 00 00 00 00');
    expect(find.text('Paiement Orange Money'), findsOneWidget);
    expect(find.text('Composer #144#'), findsWidgets);
    expect(find.text('Envoyer au client par WhatsApp'), findsOneWidget);

    await tester.tap(find.text('PAIEMENT REÇU'));
    await tester.pumpAndSettle();
    expect(ferme, isFalse);
    expect(find.textContaining('Recopiez la référence'), findsOneWidget);

    await coller(tester, 'Vous avez recu 5 000 FCFA. Ref: AB12345678');
    expect(find.textContaining('Vérifiez le paiement'), findsOneWidget);

    await coller(tester, 'Vous avez recu 35 000 FCFA. Ref: AB12345678');
    expect(find.text('Référence trouvée, montant conforme.'), findsOneWidget);
    await tester.tap(find.text('PAIEMENT REÇU'));
    await tester.pumpAndSettle();
    expect(resultat, 'AB12345678');
  });

  testWidgets('une référence déjà utilisée est refusée', (tester) async {
    final etat = AppState.instance..ajouterAuPanier(AppState.instance.pieces.first);
    final v = etat.enregistrerVente(mode: 'wave', reference: 'AB12345678');
    etat.viderPanier();
    await ouvrir(tester, 'wave');
    await tester.enterText(find.byType(TextField), 'ab12345678');
    await tester.tap(find.text('PAIEMENT REÇU'));
    await tester.pumpAndSettle();
    expect(ferme, isFalse);
    expect(find.textContaining(v.numeroRecu), findsOneWidget);
  });

  testWidgets('compte non renseigné, validation sans référence, annulation', (tester) async {
    await ouvrir(tester, 'wave', telClient: '07 00 00 00 00');
    expect(find.textContaining('n’est pas renseigné'), findsOneWidget);
    expect(find.text('Envoyer au client par WhatsApp'), findsNothing);
    await tester.tap(find.text('Je n’ai pas encore la référence'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Valider sans référence'));
    await tester.pumpAndSettle();
    expect((ferme, resultat), (true, ''));

    await ouvrir(tester, 'moov');
    await tester.tap(find.byTooltip('Annuler le paiement'));
    await tester.pumpAndSettle();
    expect((ferme, resultat), (true, null));
  });
}
