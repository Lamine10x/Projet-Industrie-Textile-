import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../models/lot_atelier.dart';
import '../models/reservation_atelier.dart';
import 'base_locale.dart';

/// Ligne d'une vente de caisse.
class LigneVente {
  final String pieceId;
  final String libelle;
  final int quantite;
  final int prixUnitaire;
  const LigneVente({required this.pieceId, required this.libelle, required this.quantite, required this.prixUnitaire});
  int get total => quantite * prixUnitaire;
}

/// Vente enregistrée à la caisse.
class Vente {
  final String id;
  final DateTime date;
  final int total;
  final String mode; // especes, wave, orange, moov
  final String regime; // detail, gros
  final String telephoneClient;
  final String nomClient;

  /// Numéro de reçu (null pour les ventes d'avant les reçus numérotés).
  final String? numero;

  /// Référence de la transaction mobile money, lue dans le SMS de confirmation.
  String reference;

  /// Espèces données par le client, pour la monnaie.
  final int? especesRecues;
  final List<LigneVente> lignes;
  Vente({
    required this.id,
    required this.date,
    required this.total,
    required this.mode,
    required this.regime,
    required this.telephoneClient,
    required this.lignes,
    this.nomClient = '',
    this.numero,
    this.reference = '',
    this.especesRecues,
  });

  String get numeroRecu => numero ?? 'JC-${id.length > 9 ? id.substring(9) : id}';

  /// Vente mobile money validée sans référence : l'argent reste à contrôler.
  /// Les anciennes ventes, d'avant ce suivi, ne sont pas signalées.
  bool get aVerifier => numero != null && mode != 'especes' && reference.isEmpty;

  int get nombrePieces => lignes.fold(0, (s, l) => s + l.quantite);
}

/// Accès aux données de l'atelier (lecture / écriture dans SQLite).
class DepotAtelier {
  final Database db;
  DepotAtelier(this.db);

  static Future<DepotAtelier> ouvrir({DatabaseFactory? fabrique, String? chemin}) async =>
      DepotAtelier(await BaseLocale.ouvrir(fabrique: fabrique, chemin: chemin));

  Future<void> fermer() => db.close();

  // ---------------------------------------------------------------- meta
  Future<String?> lireMeta(String cle) async {
    final r = await db.query('meta', where: 'cle = ?', whereArgs: [cle]);
    return r.isEmpty ? null : r.first['valeur'] as String;
  }

  Future<void> ecrireMeta(String cle, String valeur) =>
      db.insert('meta', {'cle': cle, 'valeur': valeur}, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<bool> estInitialise() async => (await lireMeta('initialise')) == '1';
  Future<void> marquerInitialise() => ecrireMeta('initialise', '1');

  // ---------------------------------------------------------------- pièces
  Future<Map<String, int>> stocksPieces() async {
    final r = await db.query('pieces');
    return {for (final l in r) l['id'] as String: l['stock'] as int};
  }

  /// Met à jour le seul stock (sans effacer la description de la pièce).
  Future<void> sauverStockPiece(String id, int stock) async {
    final n = await db.update('pieces', {'stock': stock}, where: 'id = ?', whereArgs: [id]);
    if (n == 0) await db.insert('pieces', {'id': id, 'stock': stock});
  }

  /// Lignes complètes du catalogue, dans l'ordre d'affichage.
  Future<List<Map<String, Object?>>> lignesPieces() => db.query('pieces', orderBy: 'ordre ASC, rowid ASC');

  Future<void> sauverPiece(Map<String, Object?> ligne) =>
      db.insert('pieces', ligne, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> supprimerPiece(String id) => db.delete('pieces', where: 'id = ?', whereArgs: [id]);

  // ---------------------------------------------------------------- matières
  Future<Map<String, double>> quantitesMatieres() async {
    final r = await db.query('matieres');
    return {for (final l in r) l['id'] as String: (l['quantite'] as num).toDouble()};
  }

  /// Met à jour la seule quantité (sans effacer la description de la matière).
  Future<void> sauverMatiere(String id, double quantite) async {
    final n = await db.update('matieres', {'quantite': quantite}, where: 'id = ?', whereArgs: [id]);
    if (n == 0) await db.insert('matieres', {'id': id, 'quantite': quantite});
  }

  Future<List<Map<String, Object?>>> lignesMatieres() => db.query('matieres', orderBy: 'ordre ASC, rowid ASC');

  Future<void> sauverMatiereComplete(Map<String, Object?> ligne) =>
      db.insert('matieres', ligne, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> supprimerMatiere(String id) => db.delete('matieres', where: 'id = ?', whereArgs: [id]);

  // ---------------------------------------------------------------- lots
  Future<List<LotAtelier>> chargerLots() async => (await db.query('lots', orderBy: 'ordre ASC')).map(LotAtelier.depuisLigne).toList();

  /// Remplace la liste des lots (l'ordre d'affichage est conservé).
  Future<void> sauverLots(List<Map<String, Object?>> lignes) => db.transaction((t) async {
        await t.delete('lots');
        for (final l in lignes) {
          await t.insert('lots', l);
        }
      });

  // ---------------------------------------------------------------- cuves
  Future<List<CuveTeinture>> chargerCuves() async => (await db.query('cuves', orderBy: 'rowid ASC')).map(CuveTeinture.depuisLigne).toList();

  Future<void> sauverCuve(CuveTeinture c) async {
    final n = await db.update('cuves', c.versLigne(), where: 'id = ?', whereArgs: [c.id]);
    if (n == 0) await db.insert('cuves', c.versLigne());
  }

  Future<void> supprimerCuve(String id) => db.delete('cuves', where: 'id = ?', whereArgs: [id]);

  // ---------------------------------------------------------------- mouvements de stock
  Future<void> ajouterMouvement(MouvementStock m) => db.insert('mouvements', m.versLigne());

  Future<List<MouvementStock>> chargerMouvements({int limite = 200}) async =>
      (await db.query('mouvements', orderBy: 'date DESC, id DESC', limit: limite)).map(MouvementStock.depuisLigne).toList();

  // ---------------------------------------------------------------- réservations
  Future<List<ReservationAtelier>> chargerReservations() async {
    final r = await db.query('reservations', orderBy: 'debut ASC');
    return r.map(_versReservation).toList();
  }

  Future<void> sauverReservation(ReservationAtelier r) =>
      db.insert('reservations', _depuisReservation(r), conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> supprimerReservation(String id) => db.delete('reservations', where: 'id = ?', whereArgs: [id]);

  static Map<String, Object?> _depuisReservation(ReservationAtelier r) => {
        'id': r.id,
        'client': r.client,
        'telephone': r.telephone,
        'debut': r.debut.millisecondsSinceEpoch,
        'participants': r.participants,
        'enfants': r.enfants,
        'formule': r.formule.id,
        'lieu': r.lieu,
        'notes': r.notes,
        'source': r.source,
        'statut': r.statut.index,
        'rappels': r.rappels.map((x) => x.name).join(','),
        'materiel_prepare': jsonEncode(r.materielPrepare.toList()),
        'prix_negocie': r.prixParPersonneNegocie,
        'supplements': jsonEncode([for (final s in r.supplements) {'l': s.libelle, 'm': s.montant}]),
        'remise': r.remisePourcent,
        'acompte': r.acompte,
        'encaisse': r.montantEncaisse,
        'mode_paiement': r.modePaiement,
        'reference_paiement': r.referencePaiement,
        'date_paiement': r.datePaiement?.millisecondsSinceEpoch,
      };

  static ReservationAtelier _versReservation(Map<String, Object?> m) {
    final rappels = (m['rappels'] as String)
        .split(',')
        .where((s) => s.isNotEmpty)
        .map((s) => Rappel.values.firstWhere((r) => r.name == s, orElse: () => Rappel.veilleAuSoir))
        .toSet();
    final enfants = m['enfants'] as int? ?? 0;
    return ReservationAtelier(
      id: m['id'] as String,
      client: m['client'] as String,
      telephone: m['telephone'] as String,
      debut: DateTime.fromMillisecondsSinceEpoch(m['debut'] as int),
      adultes: (m['participants'] as int) - enfants,
      enfants: enfants,
      formule: CatalogueFormules.parId(m['formule'] as String),
      lieu: m['lieu'] as String,
      notes: m['notes'] as String,
      source: m['source'] as String,
      statut: StatutReservation.values[(m['statut'] as int).clamp(0, StatutReservation.values.length - 1)],
      rappels: rappels,
      materielPrepare: (jsonDecode(m['materiel_prepare'] as String) as List).cast<String>().toSet(),
      prixParPersonneNegocie: m['prix_negocie'] as int?,
      supplements: [
        for (final s in jsonDecode(m['supplements'] as String) as List) LigneFacture(s['l'] as String, s['m'] as int),
      ],
      remisePourcent: m['remise'] as int,
      acompte: m['acompte'] as int,
      montantEncaisse: m['encaisse'] as int,
      modePaiement: m['mode_paiement'] as String?,
      referencePaiement: m['reference_paiement'] as String? ?? '',
      datePaiement: m['date_paiement'] == null ? null : DateTime.fromMillisecondsSinceEpoch(m['date_paiement'] as int),
    );
  }

  // ---------------------------------------------------------------- ventes
  Future<void> enregistrerVente(Vente v) => db.transaction((t) async {
        await t.insert('ventes', {
          'id': v.id,
          'date': v.date.millisecondsSinceEpoch,
          'total': v.total,
          'mode': v.mode,
          'regime': v.regime,
          'telephone_client': v.telephoneClient,
          'numero': v.numero,
          'nom_client': v.nomClient,
          'reference': v.reference,
          'especes_recues': v.especesRecues,
        });
        for (final l in v.lignes) {
          await t.insert('lignes_vente', {
            'vente_id': v.id,
            'piece_id': l.pieceId,
            'libelle': l.libelle,
            'quantite': l.quantite,
            'prix_unitaire': l.prixUnitaire,
          });
        }
      });

  Future<void> sauverReferenceVente(Vente v) => db.update('ventes', {'reference': v.reference}, where: 'id = ?', whereArgs: [v.id]);

  Future<List<Vente>> chargerVentes({DateTime? depuis}) async {
    final ventes = await db.query(
      'ventes',
      where: depuis == null ? null : 'date >= ?',
      whereArgs: depuis == null ? null : [depuis.millisecondsSinceEpoch],
      orderBy: 'date DESC',
    );
    final resultat = <Vente>[];
    for (final v in ventes) {
      final lignes = await db.query('lignes_vente', where: 'vente_id = ?', whereArgs: [v['id']]);
      resultat.add(Vente(
        id: v['id'] as String,
        date: DateTime.fromMillisecondsSinceEpoch(v['date'] as int),
        total: v['total'] as int,
        mode: v['mode'] as String,
        regime: v['regime'] as String,
        telephoneClient: v['telephone_client'] as String,
        numero: v['numero'] as String?,
        nomClient: v['nom_client'] as String? ?? '',
        reference: v['reference'] as String? ?? '',
        especesRecues: v['especes_recues'] as int?,
        lignes: [
          for (final l in lignes)
            LigneVente(
              pieceId: l['piece_id'] as String,
              libelle: l['libelle'] as String,
              quantite: l['quantite'] as int,
              prixUnitaire: l['prix_unitaire'] as int,
            ),
        ],
      ));
    }
    return resultat;
  }
}
