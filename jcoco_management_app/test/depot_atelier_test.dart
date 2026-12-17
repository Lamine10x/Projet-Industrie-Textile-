import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:jcoco_management_app/data/depot_atelier.dart';
import 'package:jcoco_management_app/models/reservation_atelier.dart';
import 'package:jcoco_management_app/services/app_state.dart';

void main() {
  sqfliteFfiInit();
  late DepotAtelier depot;

  setUp(() async {
    depot = await DepotAtelier.ouvrir(fabrique: databaseFactoryFfi, chemin: inMemoryDatabasePath);
  });

  tearDown(() => depot.fermer());

  test('réservation : aller-retour complet dans SQLite', () async {
    final r = ReservationAtelier(
      id: 'RES-0099',
      client: 'Famille Test',
      telephone: '07 00 00 00 00',
      debut: DateTime(2027, 3, 2, 9, 30),
      adultes: 2,
      enfants: 3,
      formule: CatalogueFormules.peinture,
      statut: StatutReservation.confirmee,
      rappels: {Rappel.matinMeme},
      materielPrepare: {'Cuve indigo prête'},
      supplements: [const LigneFacture('Transport', 5000)],
      remisePourcent: 10,
      acompte: 20000,
      montantEncaisse: 1000,
      modePaiement: 'Wave',
    );
    await depot.sauverReservation(r);
    final lu = (await depot.chargerReservations()).single;
    expect(lu.client, 'Famille Test');
    expect(lu.debut, DateTime(2027, 3, 2, 9, 30));
    expect(lu.formule.id, 'peinture');
    expect((lu.adultes, lu.enfants), (2, 3));
    expect(lu.statut, StatutReservation.confirmee);
    expect(lu.rappels, {Rappel.matinMeme});
    expect(lu.materielPrepare, {'Cuve indigo prête'});
    expect(lu.supplements.single.montant, 5000);
    expect(lu.total, r.total);
    expect(lu.resteAPayer, r.resteAPayer);

    await depot.supprimerReservation('RES-0099');
    expect(await depot.chargerReservations(), isEmpty);
  });

  test('vente et lignes de vente', () async {
    await depot.enregistrerVente(Vente(
      id: 'V-1',
      date: DateTime(2027, 1, 5, 11),
      total: 70000,
      mode: 'especes',
      regime: 'detail',
      telephoneClient: '',
      lignes: const [LigneVente(pieceId: '#BTK-GEO-01', libelle: 'Batik Géométrique', quantite: 2, prixUnitaire: 35000)],
    ));
    final v = (await depot.chargerVentes()).single;
    expect(v.total, 70000);
    expect(v.nombrePieces, 2);
  });

  test('AppState : les données survivent à un redémarrage', () async {
    // 1er lancement : données de départ enregistrées
    final avant = AppState();
    await avant.brancherDepot(depot);
    expect(await depot.estInitialise(), isTrue);

    // Modifications : vente (stock), réception de matière, nouveau lot, réservation
    final piece = avant.pieces.first;
    final stockInitial = piece.stock;
    avant.ajouterAuPanier(piece);
    avant.ajouterAuPanier(piece);
    avant.enregistrerVente(mode: 'especes');
    avant.enregistrerReception(avant.matieres.first, 10);
    final lot = avant.lancerLot(motif: 'Motif test', artisan: 'Yao', metres: 4);
    avant.reservations.first.materielPrepare.add('Tablier');
    avant.majReservation(avant.reservations.first);
    await Future<void>.delayed(const Duration(milliseconds: 200));

    // « Redémarrage » : un nouvel état relit la même base
    final apres = AppState();
    await apres.brancherDepot(depot);
    expect(apres.pieces.first.stock, stockInitial - 2);
    expect(apres.matieres.first.quantite, avant.matieres.first.quantite);
    expect(apres.lots.first.id, lot.id);
    expect(apres.reservations.first.materielPrepare, contains('Tablier'));
    expect(apres.ventes, hasLength(1));
    expect(apres.recetteDuJour, avant.recetteDuJour);
  });
}
