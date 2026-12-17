import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Base SQLite locale de l'atelier (hors ligne, sur le téléphone).
///
/// Schéma (version 6) :
/// - meta          : réglages et compteurs (clé / valeur)
/// - pieces        : catalogue des pièces finies (nom, prix, stock, photo, seuil)
/// - matieres      : matières premières (coton, cire, pigments…) et leur stock
/// - lots          : lots en fabrication et terminés (taille, matières, contrôles qualité)
/// - cuves         : cuves de teinture (état, niveau, température)
/// - mouvements    : entrées et sorties de stock (matières et pièces)
/// - reservations  : ateliers clients (rappels, matériel, facture)
/// - ventes        : ventes de la caisse
/// - lignes_vente  : détail des articles de chaque vente
class BaseLocale {
  BaseLocale._();

  static const String nomFichier = 'jcoco_atelier.db';
  static const int version = 6;

  static Future<Database> ouvrir({DatabaseFactory? fabrique, String? chemin}) async {
    final f = fabrique ?? databaseFactory;
    final lieu = chemin ?? p.join(await f.getDatabasesPath(), nomFichier);
    return f.openDatabase(
      lieu,
      options: OpenDatabaseOptions(
        version: version,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, v) => creerSchema(db),
        onUpgrade: (db, ancienne, nouvelle) async {
          if (ancienne < 2) await migrerVersV2(db);
          if (ancienne < 3) await migrerVersV3(db);
          if (ancienne < 4) await migrerVersV4(db);
          if (ancienne < 5) await migrerVersV5(db);
          if (ancienne < 6) await migrerVersV6(db);
        },
      ),
    );
  }

  static const colonnesLotsV4 = [
    'longueur TEXT', 'cuve TEXT', 'piece_id TEXT', 'pieces INTEGER', 'pieces_lancees INTEGER', //
    'lance INTEGER', 'termine INTEGER', 'consommations TEXT', 'controles TEXT', 'passages TEXT',
  ];

  static const colonnesVentesV6 = ['numero TEXT', 'nom_client TEXT', 'reference TEXT', 'especes_recues INTEGER'];
  static const colonnesReservationsV6 = ['reference_paiement TEXT', 'date_paiement INTEGER'];

  static const _tableMouvements = '''
      CREATE TABLE mouvements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date INTEGER NOT NULL,
        type TEXT NOT NULL,
        article_id TEXT NOT NULL,
        libelle TEXT NOT NULL,
        quantite REAL NOT NULL,
        unite TEXT NOT NULL,
        motif TEXT NOT NULL
      )''';

  static Future<void> creerSchema(Database db) async {
    final b = db.batch();
    b.execute('CREATE TABLE meta (cle TEXT PRIMARY KEY, valeur TEXT NOT NULL)');
    b.execute('''
      CREATE TABLE pieces (
        id TEXT PRIMARY KEY,
        stock INTEGER NOT NULL,
        nom TEXT, motif TEXT, longueur TEXT, prix INTEGER,
        etiquette TEXT, image TEXT, seuil INTEGER, ordre INTEGER
      )''');
    b.execute('''
      CREATE TABLE matieres (
        id TEXT PRIMARY KEY,
        quantite REAL NOT NULL,
        nom TEXT, unite TEXT, seuil REAL, fournisseur TEXT, categorie TEXT, ordre INTEGER
      )''');
    b.execute('''
      CREATE TABLE lots (
        id TEXT PRIMARY KEY,
        motif TEXT NOT NULL,
        artisan TEXT NOT NULL,
        metres INTEGER NOT NULL,
        etape INTEGER NOT NULL,
        ordre INTEGER NOT NULL,
        ${colonnesLotsV4.join(', ')},
        prevu INTEGER
      )''');
    b.execute(_tableMouvements);
    b.execute('''
      CREATE TABLE reservations (
        id TEXT PRIMARY KEY,
        client TEXT NOT NULL,
        telephone TEXT NOT NULL,
        debut INTEGER NOT NULL,
        participants INTEGER NOT NULL,
        enfants INTEGER NOT NULL DEFAULT 0,
        formule TEXT NOT NULL,
        lieu TEXT NOT NULL,
        notes TEXT NOT NULL,
        source TEXT NOT NULL,
        statut INTEGER NOT NULL,
        rappels TEXT NOT NULL,
        materiel_prepare TEXT NOT NULL,
        prix_negocie INTEGER,
        supplements TEXT NOT NULL,
        remise INTEGER NOT NULL,
        acompte INTEGER NOT NULL,
        encaisse INTEGER NOT NULL,
        mode_paiement TEXT,
        ${colonnesReservationsV6.join(', ')}
      )''');
    b.execute('CREATE INDEX idx_reservations_debut ON reservations(debut)');
    b.execute('''
      CREATE TABLE ventes (
        id TEXT PRIMARY KEY,
        date INTEGER NOT NULL,
        total INTEGER NOT NULL,
        mode TEXT NOT NULL,
        regime TEXT NOT NULL,
        telephone_client TEXT NOT NULL,
        ${colonnesVentesV6.join(', ')}
      )''');
    b.execute('CREATE INDEX idx_ventes_date ON ventes(date)');
    b.execute('''
      CREATE TABLE lignes_vente (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vente_id TEXT NOT NULL REFERENCES ventes(id) ON DELETE CASCADE,
        piece_id TEXT NOT NULL,
        libelle TEXT NOT NULL,
        quantite INTEGER NOT NULL,
        prix_unitaire INTEGER NOT NULL
      )''');
    b.execute(_tableCuves);
    await b.commit(noResult: true);
    await _cuvesDeDepart(db);
  }

  /// Version 1 → 2 : le catalogue devient modifiable (colonnes descriptives).
  /// Les lignes existantes gardent leur stock ; les descriptions sont complétées
  /// au démarrage à partir du catalogue par défaut.
  static Future<void> migrerVersV2(Database db) async {
    final b = db.batch();
    for (final c in ['nom TEXT', 'motif TEXT', 'longueur TEXT', 'prix INTEGER', 'etiquette TEXT', 'image TEXT', 'seuil INTEGER', 'ordre INTEGER']) {
      b.execute('ALTER TABLE pieces ADD COLUMN $c');
    }
    for (final c in ['nom TEXT', 'unite TEXT', 'seuil REAL', 'fournisseur TEXT', 'categorie TEXT', 'ordre INTEGER']) {
      b.execute('ALTER TABLE matieres ADD COLUMN $c');
    }
    await b.commit(noResult: true);
  }

  /// Version 2 → 3 : les participants sont séparés en adultes et enfants
  /// (`participants` reste le total, `enfants` en est une partie).
  static Future<void> migrerVersV3(Database db) async {
    await db.execute('ALTER TABLE reservations ADD COLUMN enfants INTEGER NOT NULL DEFAULT 0');
    await conserverAnciensPrix(db);
  }

  /// Version 3 → 4 : suivi de production (taille, pièces, matières, contrôles qualité)
  /// et journal des mouvements de stock.
  static Future<void> migrerVersV4(Database db) async {
    final b = db.batch();
    for (final c in colonnesLotsV4) {
      b.execute('ALTER TABLE lots ADD COLUMN $c');
    }
    b.execute(_tableMouvements);
    await b.commit(noResult: true);
  }

  static const _tableCuves = '''
      CREATE TABLE cuves (
        id TEXT PRIMARY KEY,
        nom TEXT NOT NULL,
        couleur INTEGER NOT NULL,
        etat TEXT NOT NULL,
        niveau INTEGER,
        temperature INTEGER,
        releve INTEGER
      )''';

  static Future<void> _cuvesDeDepart(DatabaseExecutor db) async {
    for (final (id, nom, couleur) in [('CUVE-1', 'Indigo', 0xFF283593), ('CUVE-2', 'Ocre', 0xFFA23E18), ('CUVE-3', 'Vert savane', 0xFF059669)]) {
      await db.insert('cuves', {'id': id, 'nom': nom, 'couleur': couleur, 'etat': 'En préparation'});
    }
  }

  /// Version 4 → 5 : cuves suivies et date prévue des lots.
  static Future<void> migrerVersV5(Database db) async {
    await db.execute('ALTER TABLE lots ADD COLUMN prevu INTEGER');
    await db.execute(_tableCuves);
    await _cuvesDeDepart(db);
  }

  /// Version 5 → 6 : reçus numérotés et référence des paiements Wave / Orange Money / Moov.
  static Future<void> migrerVersV6(Database db) async {
    final b = db.batch();
    for (final c in colonnesVentesV6) {
      b.execute('ALTER TABLE ventes ADD COLUMN $c');
    }
    for (final c in colonnesReservationsV6) {
      b.execute('ALTER TABLE reservations ADD COLUMN $c');
    }
    await b.commit(noResult: true);
  }

  /// Les ateliers terminés ou déjà encaissés gardent le prix de leur formule d'avant
  /// la version 3 : une facture réglée ne doit pas changer de montant.
  static Future<void> conserverAnciensPrix(DatabaseExecutor db) => db.execute('''
      UPDATE reservations
      SET prix_negocie = CASE formule WHEN 'peinture' THEN 20000 WHEN 'tiedye' THEN 12000 ELSE 15000 END
      WHERE prix_negocie IS NULL AND (statut = 2 OR encaisse > 0)''');
}
