import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:jcoco_management_app/data/base_locale.dart';
import 'package:jcoco_management_app/data/depot_atelier.dart';
import 'package:jcoco_management_app/models/reservation_atelier.dart';
import 'package:jcoco_management_app/screens/statistiques_screen.dart';
import 'package:jcoco_management_app/services/app_state.dart';
import 'package:jcoco_management_app/services/sauvegarde_service.dart';

/// Retire du schéma actuel ce qui n'existait pas en version 2.
Future<void> versSchemaV2(Database db) async {
  await db.execute('ALTER TABLE reservations DROP COLUMN enfants');
  for (final c in BaseLocale.colonnesLotsV4) {
    await db.execute('ALTER TABLE lots DROP COLUMN ${c.split(' ').first}');
  }
  await db.execute('ALTER TABLE lots DROP COLUMN prevu');
  for (final c in BaseLocale.colonnesVentesV6) {
    await db.execute('ALTER TABLE ventes DROP COLUMN ${c.split(' ').first}');
  }
  for (final c in BaseLocale.colonnesReservationsV6) {
    await db.execute('ALTER TABLE reservations DROP COLUMN ${c.split(' ').first}');
  }
  await db.execute('DROP TABLE mouvements');
  await db.execute('DROP TABLE cuves');
}

void main() {
  sqfliteFfiInit();
  late Directory tmp;

  setUpAll(() => initializeDateFormatting('fr_FR'));
  setUp(() => tmp = Directory.systemTemp.createTempSync('jcoco_test'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('migration v1 → v2 : le stock est conservé et la description complétée', () async {
    final chemin = p.join(tmp.path, 'v1.db');
    final defaut = AppState().pieces.first;
    final v1 = await databaseFactoryFfi.openDatabase(chemin,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, v) async {
            await BaseLocale.creerSchema(db);
            await db.execute('DROP TABLE pieces');
            await db.execute('DROP TABLE matieres');
            await versSchemaV2(db);
            await db.execute('CREATE TABLE pieces (id TEXT PRIMARY KEY, stock INTEGER NOT NULL)');
            await db.execute('CREATE TABLE matieres (id TEXT PRIMARY KEY, quantite REAL NOT NULL)');
          },
        ));
    await v1.insert('pieces', {'id': defaut.id, 'stock': 3});
    await v1.insert('meta', {'cle': 'initialise', 'valeur': '1'});
    await v1.close();

    final depot = await DepotAtelier.ouvrir(fabrique: databaseFactoryFfi, chemin: chemin);
    final etat = AppState();
    await etat.brancherDepot(depot);
    expect(etat.pieces.single.id, defaut.id);
    expect(etat.pieces.single.stock, 3);
    expect(etat.pieces.single.nom, defaut.nom);
    final ligne = (await depot.lignesPieces()).single;
    expect(ligne['nom'], defaut.nom);
    expect(ligne['prix'], defaut.prixUnitaire);
    await depot.fermer();
  });

  test('catalogue : ajout, modification et suppression persistés', () async {
    final depot = await DepotAtelier.ouvrir(fabrique: databaseFactoryFfi, chemin: inMemoryDatabasePath);
    final etat = AppState();
    await etat.brancherDepot(depot);
    final n = etat.pieces.length;
    final piece = PieceBatik(id: etat.nouvelId('PB'), nom: 'Pagne test', motif: 'Spirale', longueur: '6 yards', stock: 2, prixUnitaire: 45000, imageUri: 'assets/x.jpg');
    etat.enregistrerPiece(piece);
    piece.prixUnitaire = 50000;
    etat.enregistrerPiece(piece);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final relu = AppState();
    await relu.brancherDepot(depot);
    expect(relu.pieces.length, n + 1);
    final lu = relu.pieces.last;
    expect(lu.nom, 'Pagne test');
    expect(lu.prixUnitaire, 50000);
    expect(lu.enAlerte, isTrue);

    relu.supprimerPiece(lu);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect((await depot.lignesPieces()).length, n);
    await depot.fermer();
  });

  test('sauvegarde : export puis restauration sur un autre téléphone, photo comprise', () async {
    final photo = File(p.join(tmp.path, 'PB-1_123.jpg'))..writeAsBytesSync([1, 2, 3, 4]);
    final source = await DepotAtelier.ouvrir(fabrique: databaseFactoryFfi, chemin: inMemoryDatabasePath);
    final etat = AppState();
    await etat.brancherDepot(source);
    etat.pieces.first
      ..imageUri = photo.path
      ..stock = 7;
    etat.enregistrerPiece(etat.pieces.first);
    await source.enregistrerVente(Vente(
      id: 'V-1',
      date: DateTime(2026, 3, 1, 10),
      total: 30000,
      mode: 'wave',
      regime: 'detail',
      telephoneClient: '',
      lignes: [LigneVente(pieceId: etat.pieces.first.id, libelle: etat.pieces.first.nom, quantite: 1, prixUnitaire: 30000)],
    ));
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final json = await SauvegardeService.exporterJson(source.db);
    expect(jsonDecode(json)['photos'], contains('PB-1_123.jpg'));
    final resume = SauvegardeService.lireResume(json);
    expect(resume.ventes, 1);
    expect(resume.photos, 1);
    await source.fermer();

    final dossierCible = Directory(p.join(tmp.path, 'cible'))..createSync();
    final cible = await DepotAtelier.ouvrir(fabrique: databaseFactoryFfi, chemin: inMemoryDatabasePath);
    await SauvegardeService.restaurerJson(cible.db, json, dossierPhotos: dossierCible);
    final restaure = AppState();
    await restaure.brancherDepot(cible);
    expect(restaure.pieces.first.stock, 7);
    expect(restaure.pieces.first.imageUri, p.join(dossierCible.path, 'PB-1_123.jpg'));
    expect(File(restaure.pieces.first.imageUri).readAsBytesSync(), [1, 2, 3, 4]);
    expect(restaure.ventes.single.total, 30000);
    await cible.fermer();
  });

  Map<String, Object?> ancienneResa(String id, {required int statut, int encaisse = 0}) => {
        'id': id, 'client': 'Test', 'telephone': '', 'debut': 0, 'participants': 4, 'formule': 'peinture', 'lieu': '', 'notes': '',
        'source': '', 'statut': statut, 'rappels': '', 'materiel_prepare': '[]', 'supplements': '[]', 'remise': 0, 'acompte': 0, 'encaisse': encaisse,
      };

  void verifierAnciennes(List<ReservationAtelier> l) {
    final totaux = {for (final r in l) r.id: r.total};
    expect(totaux, {'RES-1': 40000, 'RES-2': 80000, 'RES-3': 80000}, reason: 'une facture réglée garde son montant');
    expect(l.every((r) => r.adultes == 4 && r.enfants == 0), isTrue);
  }

  test('migration v2 → v3 : participants en adultes, factures réglées inchangées', () async {
    final chemin = p.join(tmp.path, 'v2.db');
    final v2 = await databaseFactoryFfi.openDatabase(chemin,
        options: OpenDatabaseOptions(
          version: 2,
          onCreate: (db, v) async {
            await BaseLocale.creerSchema(db);
            await versSchemaV2(db);
          },
        ));
    await v2.insert('lots', {'id': 'L1', 'motif': 'M', 'artisan': 'A', 'metres': 110, 'etape': 3, 'ordre': 0});
    await v2.insert('reservations', ancienneResa('RES-1', statut: 1));
    await v2.insert('reservations', ancienneResa('RES-2', statut: 2));
    await v2.insert('reservations', ancienneResa('RES-3', statut: 1, encaisse: 80000));
    await v2.close();

    final depot = await DepotAtelier.ouvrir(fabrique: databaseFactoryFfi, chemin: chemin);
    final lot = (await depot.chargerLots()).single;
    expect((lot.pieces, lot.longueur, lot.etape), (30, '4 yards', 3));
    expect(await depot.chargerMouvements(), isEmpty);
    expect((await depot.chargerCuves()).map((c) => c.niveau), [null, null, null]);
    verifierAnciennes(await depot.chargerReservations());
    await depot.fermer();
  });

  test('sauvegarde d’une ancienne version : mêmes règles à la restauration', () async {
    final depot = await DepotAtelier.ouvrir(fabrique: databaseFactoryFfi, chemin: inMemoryDatabasePath);
    final json = jsonEncode({
      'format': SauvegardeService.format,
      'schema': 2,
      'tables': {
        'reservations': [ancienneResa('RES-1', statut: 1), ancienneResa('RES-2', statut: 2), ancienneResa('RES-3', statut: 1, encaisse: 80000)],
      },
    });
    await SauvegardeService.restaurerJson(depot.db, json, dossierPhotos: tmp);
    verifierAnciennes(await depot.chargerReservations());
    await depot.fermer();
  });

  test('sauvegarde : un fichier quelconque est refusé', () {
    expect(() => SauvegardeService.lireResume('{"a":1}'), throwsFormatException);
    expect(() => SauvegardeService.lireResume('pas du json'), throwsFormatException);
  });

  test('statistiques : période, gros / détail et pièces les plus vendues', () {
    Vente v(String id, DateTime d, int total, String regime, String piece, int q) => Vente(
        id: id, date: d, total: total, mode: 'especes', regime: regime, telephoneClient: '',
        lignes: [LigneVente(pieceId: piece, libelle: piece, quantite: q, prixUnitaire: total ~/ q)]);
    final maintenant = DateTime(2026, 3, 15, 18);
    final ventes = [
      v('1', DateTime(2026, 3, 15, 9), 20000, 'detail', 'Indigo', 1),
      v('2', DateTime(2026, 3, 10, 9), 90000, 'gros', 'Ocre', 6),
      v('3', DateTime(2026, 1, 5, 9), 40000, 'detail', 'Indigo', 2),
    ];
    final semaine = StatsVentes.pour(ventes, Periode.semaine, maintenant: maintenant);
    expect(semaine.ventes.length, 2);
    expect(semaine.recette, 110000);
    expect(semaine.recetteRegime('gros'), 90000);
    expect(semaine.serie().length, 7);
    expect(semaine.serie().last.$3, 20000);

    final saison = StatsVentes.pour(ventes, Periode.saison, maintenant: maintenant);
    expect(saison.recette, 150000);
    expect(saison.panierMoyen, 50000);
    expect(saison.topPieces().first.key, 'Ocre');
    expect(saison.topPieces().first.value.$1, 6);
  });
}
