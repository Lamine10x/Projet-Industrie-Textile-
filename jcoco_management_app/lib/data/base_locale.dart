import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Base SQLite locale de l'atelier (hors ligne, sur le téléphone).
///
/// Schéma (version 3) :
/// - meta          : réglages et compteurs (clé / valeur)
/// - pieces        : catalogue des pièces finies (nom, prix, stock, photo, seuil)
/// - matieres      : matières premières (coton, cire, pigments…) et leur stock
/// - lots          : lots en fabrication dans le pipeline
/// - reservations  : ateliers clients (rappels, matériel, facture)
/// - ventes        : ventes de la caisse
/// - lignes_vente  : détail des articles de chaque vente
class BaseLocale {
  BaseLocale._();

  static const String nomFichier = 'jcoco_atelier.db';
  static const int version = 3;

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
        },
      ),
    );
  }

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
        ordre INTEGER NOT NULL
      )''');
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
        mode_paiement TEXT
      )''');
    b.execute('CREATE INDEX idx_reservations_debut ON reservations(debut)');
    b.execute('''
      CREATE TABLE ventes (
        id TEXT PRIMARY KEY,
        date INTEGER NOT NULL,
        total INTEGER NOT NULL,
        mode TEXT NOT NULL,
        regime TEXT NOT NULL,
        telephone_client TEXT NOT NULL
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
    await b.commit(noResult: true);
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

  /// Les ateliers terminés ou déjà encaissés gardent le prix de leur formule d'avant
  /// la version 3 : une facture réglée ne doit pas changer de montant.
  static Future<void> conserverAnciensPrix(DatabaseExecutor db) => db.execute('''
      UPDATE reservations
      SET prix_negocie = CASE formule WHEN 'peinture' THEN 20000 WHEN 'tiedye' THEN 12000 ELSE 15000 END
      WHERE prix_negocie IS NULL AND (statut = 2 OR encaisse > 0)''');
}
