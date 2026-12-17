import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:jcoco_management_app/data/depot_atelier.dart';
import 'package:jcoco_management_app/screens/production_sheets.dart';
import 'package:jcoco_management_app/services/app_state.dart';

void main() {
  sqfliteFfiInit();
  late AppState etat;
  late PieceBatik piece; // 4 yards
  late MatierePremiere coton, cire; // 12 yards, 3,5 kg

  setUp(() {
    etat = AppState();
    piece = etat.pieces.first;
    coton = etat.matieres[0];
    cire = etat.matieres[1];
  });

  ConsommationLot conso(MatierePremiere m, double q) => ConsommationLot(matiereId: m.id, nom: m.nom, unite: m.unite, quantite: q);
  LotAtelier lancer({int pieces = 2}) =>
      etat.lancerLot(piece: piece, pieces: pieces, artisan: 'Yao', consommations: [conso(coton, 4.0 * pieces), conso(cire, 0.25 * pieces)]);
  void jusquAuControle(LotAtelier l) {
    while (l.etape < LotAtelier.etapeControle) {
      etat.validerEtape(l);
    }
  }

  ControleQualite controle(int ok, {int reprises = 0, int rebuts = 0}) =>
      ControleQualite(date: DateTime.now(), conformes: ok, reprises: reprises, rebuts: rebuts, defauts: const ['Tache']);

  test('lancer un lot retire les matières et note les mouvements', () {
    final lot = lancer();
    expect(coton.quantite, 4);
    expect(cire.quantite, 3);
    expect((lot.longueur, lot.pieces, lot.pieceId), ('4 yards', 2, piece.id));
    expect(etat.mouvements.map((m) => m.quantite), containsAll([-8.0, -0.5]));
  });

  test('stock insuffisant : rien n’est lancé ni retiré', () {
    final avant = etat.lots.length;
    expect(() => lancer(pieces: 4), throwsStateError); // 16 yards pour 12 en stock
    expect((etat.lots.length, coton.quantite, cire.quantite), (avant, 12.0, 3.5));
  });

  test('matières proposées : tissu selon la taille, puis dernier lot de la même pièce', () {
    expect(etat.matieresProposees(piece, 3), {coton.id: 12.0});
    lancer();
    expect(etat.matieresProposees(piece, 1), {coton.id: 4.0, cire.id: 0.25});
    final sixYards = etat.pieces.firstWhere((p) => p.longueur == '6 yards');
    expect(etat.matieresProposees(sixYards, 2), {coton.id: 12.0});
  });

  test('contrôle : seules les pièces conformes entrent en stock, les reprises repartent en cuve', () {
    final stock = piece.stock;
    final lot = lancer(pieces: 3);
    expect(() => etat.controlerLot(lot, controle(3), piece: piece), throwsStateError, reason: 'pas encore en finition');
    jusquAuControle(lot);
    etat.validerEtape(lot);
    expect(lot.etape, LotAtelier.etapeControle, reason: 'impossible de terminer sans contrôle');

    etat.controlerLot(lot, controle(1, reprises: 1, rebuts: 1), piece: piece);
    expect(piece.stock, stock + 1);
    expect((lot.etape, lot.pieces, lot.estTermine), (LotAtelier.etapeReprise, 1, false));

    jusquAuControle(lot);
    etat.controlerLot(lot, controle(1), piece: piece);
    expect(piece.stock, stock + 2);
    expect(etat.lots, isNot(contains(lot)));
    expect(etat.lotsTermines, [lot]);
    expect((lot.conformes, lot.rebuts, lot.piecesLancees), (2, 1, 3));
    expect(etat.controlesDuMois, hasLength(2));
  });

  test('suppression : les matières reviennent seulement si rien n’est commencé', () {
    etat.annulerLot(lancer());
    expect(coton.quantite, 12);
    final commence = lancer();
    etat.validerEtape(commence);
    etat.annulerLot(commence);
    expect(coton.quantite, 4);
  });

  test('stock par taille, du plus court au plus long', () {
    etat.pieces.add(PieceBatik(id: 'R', nom: 'R', motif: '', longueur: 'Rouleau', stock: 1, prixUnitaire: 1, imageUri: 'assets/x'));
    expect(etat.stockParTaille, {'4 yards': 21, '6 yards': 8, 'Rouleau': 1});
    expect(etat.stockParTaille.keys.last, 'Rouleau');
  });

  test('retard : seulement à partir du lendemain du jour prévu', () {
    final lot = lancer();
    final auj = DateTime.now();
    lot.prevu = DateTime(auj.year, auj.month, auj.day);
    expect(lot.enRetard, isFalse);
    lot.prevu = DateTime(auj.year, auj.month, auj.day - 1);
    expect(etat.lotsEnRetard, [lot]);
  });

  test('saison : janvier à juin, la prochaine dès juillet', () {
    expect(AppState.moisDeSaison(DateTime(2026, 12, 17)).first, DateTime(2027, 1));
    expect(AppState.moisDeSaison(DateTime(2027, 6, 30)).last, DateTime(2027, 6));
  });

  test('cuve : montre les lots qui y trempent', () {
    final lot = lancer();
    etat.affecterCuve(lot, 'CUVE-2');
    expect(etat.lotsDansCuve(etat.cuves[1]), isEmpty, reason: 'pas encore en cuve');
    etat.validerEtape(lot);
    etat.validerEtape(lot);
    expect(etat.lotsDansCuve(etat.cuves[1]), [lot]);
  });

  test('effacer un lot terminé ne change pas le stock', () {
    final lot = lancer();
    jusquAuControle(lot);
    etat.controlerLot(lot, controle(2), piece: piece);
    final stock = piece.stock;
    etat.effacerLotTermine(lot);
    expect((etat.lotsTermines.length, etat.controlesDuMois.length, piece.stock), (0, 0, stock));
  });

  test('quantités lisibles', () {
    expect([12.0, 3.5, 0.25, 100.0, 0.0].map(formaterQuantite), ['12', '3,5', '0,25', '100', '0']);
  });

  test('lots, contrôles et mouvements survivent à un redémarrage', () async {
    final depot = await DepotAtelier.ouvrir(fabrique: databaseFactoryFfi, chemin: inMemoryDatabasePath);
    await etat.brancherDepot(depot);
    final lot = lancer();
    jusquAuControle(lot);
    etat.controlerLot(lot, controle(2), piece: piece);
    final enCours = etat.lancerLot(piece: piece, pieces: 1, artisan: 'Awa', cuve: 'CUVE-1');
    etat.definirObjectif(DateTime(2027, 1), 40);
    etat.cuves.first.niveau = 70;
    etat.enregistrerCuve(etat.cuves.first);
    etat.planifierLot(enCours, DateTime(2027, 1, 20));
    await Future<void>.delayed(const Duration(milliseconds: 200));

    final relu = AppState();
    await relu.brancherDepot(depot);
    final t = relu.lotsTermines.single;
    expect((t.id, t.conformes, t.consommations.length, t.passages.length), (lot.id, 2, 2, 6));
    expect((relu.lots.first.id, relu.lots.first.cuve), (enCours.id, 'CUVE-1'));
    expect(relu.pieces.first.stock, piece.stock);
    expect(relu.matieres.first.quantite, 4);
    expect(relu.mouvements, hasLength(3));
    expect(relu.objectifDe(DateTime(2027, 1, 31)), 40);
    expect(relu.lots.first.prevu, DateTime(2027, 1, 20));
    expect(relu.cuves.map((c) => c.niveau), [70, null, null]);
    await depot.fermer();
  });

  group('écrans (téléphone étroit)', () {
    Future<void> ouvrir(WidgetTester tester, void Function(BuildContext) action) async {
      await initializeDateFormatting('fr_FR');
      tester.view
        ..physicalSize = const Size(360, 2200)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => action(c), child: const Text('Ouvrir')))),
      ));
      await tester.tap(find.text('Ouvrir'));
      await tester.pumpAndSettle();
    }

    Future<void> fini(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    testWidgets('nouveau lot : tissu calculé, refus si le stock manque', (tester) async {
      final avant = etat.lots.length;
      await ouvrir(tester, (c) => ouvrirNouveauLot(c, etat, piece: piece));
      String tissu() => tester.widget<TextFormField>(find.byKey(ValueKey('qte-${coton.id}'))).controller!.text;
      expect(tissu(), '4');
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('Ajouter : Nombre de pièces'));
        await tester.pump();
      }
      expect(tissu(), '16');
      await tester.tap(find.byType(ActionChip).first);
      await tester.tap(find.text('LANCER LE LOT'));
      await tester.pumpAndSettle();
      expect(find.text('Stock insuffisant'), findsOneWidget);
      expect(etat.lots.length, avant);

      await tester.tap(find.byTooltip('Retirer : Nombre de pièces'));
      await tester.pump();
      await tester.tap(find.text('LANCER LE LOT'));
      await tester.pump();
      expect(etat.lots.length, avant + 1);
      expect(coton.quantite, 0);
      await fini(tester);
    });

    testWidgets('contrôle qualité : un défaut est demandé pour les pièces écartées', (tester) async {
      final stock = piece.stock;
      final lot = lancer();
      jusquAuControle(lot);
      await ouvrir(tester, (c) => ouvrirControleQualite(c, etat, lot));
      await tester.tap(find.byTooltip('Ajouter : Rebut'));
      await tester.pump();
      expect(find.text('2 pièces contrôlées sur 2 prévues'), findsOneWidget);
      await tester.tap(find.text('VALIDER LE CONTRÔLE'));
      await tester.pump();
      expect(find.text('Choisissez au moins un défaut.'), findsOneWidget);
      await tester.tap(find.text('Traces de cire'));
      await tester.pump();
      await tester.tap(find.text('VALIDER LE CONTRÔLE'));
      await tester.pump();
      expect(piece.stock, stock + 1);
      expect(lot.controles.single.defauts, ['Traces de cire']);
      await fini(tester);
    });

    testWidgets('fiche, lots terminés, livraison et mouvements s’affichent', (tester) async {
      final lot = lancer()..prevu = DateTime(2026, 1, 5);
      etat.definirObjectif(AppState.moisDeSaison().first, 80);
      for (final action in <void Function(BuildContext)>[
        (c) => ouvrirFicheLot(c, etat, lot),
        (c) => ouvrirMouvements(c, etat),
        (c) => ouvrirReceptionLivraison(c, etat),
        (c) => ouvrirLotsTermines(c, etat),
        (c) => ouvrirCuve(c, etat, cuve: etat.cuves.first),
        (c) => ouvrirPlanning(c, etat),
      ]) {
        await ouvrir(tester, action);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Fermer'));
        await tester.pumpAndSettle();
      }
    });
  });
}
