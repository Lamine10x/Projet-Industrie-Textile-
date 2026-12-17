import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jcoco_management_app/core/constants/paiement_config.dart';
import 'package:jcoco_management_app/data/base_locale.dart';
import 'package:jcoco_management_app/data/depot_atelier.dart';
import 'package:jcoco_management_app/models/recu.dart';
import 'package:jcoco_management_app/models/reservation_atelier.dart';
import 'package:jcoco_management_app/screens/recu_sheet.dart';
import 'package:jcoco_management_app/services/app_state.dart';
import 'package:jcoco_management_app/services/recu_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'ecrans_stocks_production_test.dart' show chargerPolices;

/// Dossier facultatif où déposer le PDF et l'image du reçu pour les regarder.
final String? _apercu = Platform.environment['APERCU_RECU'];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    await chargerPolices();
  });

  Vente venteGros() {
    final etat = AppState()..setTarifRegime('gros');
    for (var i = 0; i < 3; i++) {
      etat.ajouterAuPanier(etat.pieces.first);
    }
    return etat.enregistrerVente(mode: 'wave', telephoneClient: '07 00 00 00 00', nomClient: 'Boutique d’Œuvres “Awa”', reference: 'TEST123456');
  }

  test('reçu en gros : les lignes moins la remise donnent le total', () {
    final r = Recu.vente(venteGros());
    expect(r.remise, greaterThan(0));
    expect(r.sousTotal - r.remise, r.total);
    expect(r.libelleRemise, 'Remise gros (-25 %)');
    expect(r.message, contains('Remise gros'));
    expect(r.message, contains('TEST123456'));
    expect(r.statut, StatutRecu.paye);
  });

  test('numéros qui se suivent, référence unique, paiement à vérifier', () async {
    final depot = await DepotAtelier.ouvrir(fabrique: databaseFactoryFfi, chemin: inMemoryDatabasePath);
    addTearDown(depot.fermer);
    final etat = AppState();
    await etat.brancherDepot(depot);
    final annee = DateTime.now().year;

    etat.ajouterAuPanier(etat.pieces.first);
    final v1 = etat.enregistrerVente(mode: 'especes', especesRecues: etat.totalCaisse + 5000);
    expect(v1.numeroRecu, 'JC-$annee-0001');
    expect(v1.aVerifier, isFalse);
    expect(Recu.vente(v1).monnaie, 5000);
    await Future<void>.delayed(const Duration(milliseconds: 5));

    final v2 = etat.enregistrerVente(mode: 'orange');
    expect(v2.numeroRecu, 'JC-$annee-0002');
    expect(Recu.vente(v2).statut, StatutRecu.aVerifier);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    etat.confirmerPaiementVente(v2, 'PP261217.1030.A1');
    etat.definirComptePaiement('orange', '07 00 00 00 00');
    await Future<void>.delayed(const Duration(milliseconds: 100));

    final relu = AppState();
    await relu.brancherDepot(depot);
    expect(relu.ventesAVerifier, isEmpty);
    expect(relu.recuAvecReference('PP261217.1030.A1'), 'JC-$annee-0002');
    expect(relu.ventes.last.especesRecues, v1.total + 5000);
    expect(await depot.lireMeta('compte_orange'), '07 00 00 00 00');
    relu.ajouterAuPanier(relu.pieces.first);
    expect(relu.enregistrerVente(mode: 'especes').numeroRecu, 'JC-$annee-0003');
    await Future<void>.delayed(const Duration(milliseconds: 100));
    PaiementConfig.definir('orange', '');
  });

  test('base version 5 : les ventes existantes sont gardées et relues', () async {
    final dossier = Directory.systemTemp.createTempSync('jcoco');
    addTearDown(() => dossier.deleteSync(recursive: true));
    final chemin = '${dossier.path}/v5.db';
    final ancienne = await databaseFactoryFfi.openDatabase(chemin);
    await BaseLocale.creerSchema(ancienne);
    for (final c in BaseLocale.colonnesVentesV6) {
      await ancienne.execute('ALTER TABLE ventes DROP COLUMN ${c.split(' ').first}');
    }
    for (final c in BaseLocale.colonnesReservationsV6) {
      await ancienne.execute('ALTER TABLE reservations DROP COLUMN ${c.split(' ').first}');
    }
    await ancienne.insert('ventes', {'id': 'V-1765960000123', 'date': 1765960000123, 'total': 35000, 'mode': 'wave', 'regime': 'detail', 'telephone_client': ''});
    await ancienne.setVersion(5);
    await ancienne.close();

    final depot = await DepotAtelier.ouvrir(fabrique: databaseFactoryFfi, chemin: chemin);
    final v = (await depot.chargerVentes()).single;
    expect(v.total, 35000);
    expect(v.numeroRecu, 'JC-000123');
    expect(v.aVerifier, isFalse, reason: 'les ventes d’avant ce suivi ne sont pas signalées');
    await depot.fermer();
  });

  test('reçu d’atelier : acompte, puis soldé ; relu depuis la base', () async {
    final r = ReservationAtelier(id: 'RES-0042', client: 'Client Test', telephone: '', debut: DateTime(2027, 3, 2, 10), adultes: 2, enfants: 1, formule: CatalogueFormules.peinture, acompte: 10000);
    expect(Recu.atelier(r).statut, StatutRecu.resteAPayer);
    expect(Recu.atelier(r).message, contains('Reste à payer'));
    r
      ..montantEncaisse = r.resteAPayer
      ..modePaiement = 'Wave'
      ..datePaiement = DateTime(2027, 3, 2, 12, 30);
    expect(Recu.atelier(r).statut, StatutRecu.aVerifier);
    r.referencePaiement = 'T1234567';
    final depot = await DepotAtelier.ouvrir(fabrique: databaseFactoryFfi, chemin: inMemoryDatabasePath);
    await depot.sauverReservation(r);
    final lu = Recu.atelier((await depot.chargerReservations()).single);
    expect(lu.statut, StatutRecu.paye);
    expect(lu.dateTexte, '02/03/2027 à 12:30');
    await depot.fermer();
  });

  testWidgets('PDF et affichage du reçu', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2340)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final vente = venteGros();
    await tester.runAsync(() async {
      final octets = await RecuService.pdf(Recu.vente(vente));
      expect(String.fromCharCodes(octets.take(4)), '%PDF');
      if (_apercu != null) File('$_apercu/recu.pdf').writeAsBytesSync(octets);
    });
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(fontFamily: 'Roboto'),
      home: Scaffold(body: Builder(builder: (c) => Center(child: TextButton(onPressed: () => ouvrirRecuVente(c, vente), child: const Text('ouvrir'))))),
    ));
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    expect(find.text('PAYÉ'), findsOneWidget);
    expect(find.text('Envoyer PDF'), findsOneWidget);
    expect(tester.takeException(), isNull);
    if (_apercu != null) {
      final couche = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      await tester.runAsync(() async {
        final image = await couche.toImage(const Rect.fromLTWH(0, 0, 1080, 2340));
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$_apercu/recu.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
  });
}
