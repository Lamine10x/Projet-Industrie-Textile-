import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jcoco_management_app/screens/paiement_mobile_sheet.dart';

void main() {
  Future<bool?> ouvrirSheet(WidgetTester tester, String mode, {String telClient = ''}) async {
    bool? resultat;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              resultat = await showPaiementMobileSheet(context, mode: mode, montant: 35000, telClient: telClient);
            },
            child: const Text('payer'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('payer'));
    await tester.pumpAndSettle();
    return resultat;
  }

  testWidgets('Orange Money : instructions, montant et validation', (tester) async {
    bool? resultat;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              resultat = await showPaiementMobileSheet(context, mode: 'orange', montant: 35000, telClient: '07 88 44 22 10');
            },
            child: const Text('payer'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('payer'));
    await tester.pumpAndSettle();

    expect(find.text('Paiement Orange Money'), findsOneWidget);
    expect(find.text('35000 FCFA'), findsOneWidget);
    expect(find.text('Composer #144#'), findsWidgets);
    expect(find.text('Envoyer au client par WhatsApp'), findsOneWidget);

    await tester.ensureVisible(find.text('PAIEMENT REÇU'));
    await tester.tap(find.text('PAIEMENT REÇU'));
    await tester.pumpAndSettle();
    expect(resultat, isTrue);
  });

  testWidgets('Wave sans identifiant marchand : avertissement affiché', (tester) async {
    await ouvrirSheet(tester, 'wave');
    expect(find.text('Paiement Wave'), findsOneWidget);
    expect(find.textContaining('non configuré'), findsOneWidget);
    // Pas de numéro client : pas de bouton WhatsApp
    expect(find.text('Envoyer au client par WhatsApp'), findsNothing);
  });
}
