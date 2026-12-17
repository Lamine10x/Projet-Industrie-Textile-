import 'dart:convert';
import 'dart:math';

/// Matière retirée du stock pour fabriquer un lot.
class ConsommationLot {
  final String matiereId;
  final String nom;
  final String unite;
  final double quantite;
  const ConsommationLot({required this.matiereId, required this.nom, required this.unite, required this.quantite});

  Map<String, Object?> versJson() => {'id': matiereId, 'nom': nom, 'unite': unite, 'q': quantite};

  static ConsommationLot depuisJson(Map<String, dynamic> j) => ConsommationLot(
        matiereId: j['id'] as String,
        nom: j['nom'] as String,
        unite: j['unite'] as String,
        quantite: (j['q'] as num).toDouble(),
      );
}

/// Défauts recherchés pendant le contrôle qualité d'un batik.
class DefautsQualite {
  DefautsQualite._();

  static const tous = ['Teinte irrégulière', 'Traces de cire', 'Motif décalé ou flou', 'Tache', 'Trou ou accroc', 'Longueur non conforme'];
}

/// Résultat d'un contrôle qualité : chaque pièce est conforme, à reprendre ou au rebut.
class ControleQualite {
  final DateTime date;
  final int conformes;
  final int reprises;
  final int rebuts;
  final List<String> defauts;
  final String note;
  const ControleQualite({
    required this.date,
    required this.conformes,
    this.reprises = 0,
    this.rebuts = 0,
    this.defauts = const [],
    this.note = '',
  });

  int get controlees => conformes + reprises + rebuts;

  Map<String, Object?> versJson() => {
        'date': date.millisecondsSinceEpoch,
        'ok': conformes,
        'reprises': reprises,
        'rebuts': rebuts,
        'defauts': defauts,
        'note': note,
      };

  static ControleQualite depuisJson(Map<String, dynamic> j) => ControleQualite(
        date: DateTime.fromMillisecondsSinceEpoch(j['date'] as int),
        conformes: j['ok'] as int,
        reprises: j['reprises'] as int,
        rebuts: j['rebuts'] as int,
        defauts: (j['defauts'] as List).cast<String>(),
        note: j['note'] as String,
      );
}

/// Passage d'un lot à une étape (une reprise peut y repasser).
typedef PassageEtape = ({int etape, DateTime date});

/// Lot de production : étapes 1 à 5 dans le pipeline, 6 une fois terminé.
class LotAtelier {
  static const int etapeControle = 5;
  static const int etapeReprise = 3; // les pièces à reprendre repartent en cuve
  static const int etapeTermine = 6;

  final String id;
  final String motif;
  final String artisan;
  final String longueur; // taille des pièces : « 4 yards », « Rouleau »…
  String cuve; // identifiant d'une [CuveTeinture], vide si non choisie

  /// Pièce du catalogue fabriquée par ce lot (son stock augmente après contrôle).
  String? pieceId;

  final int piecesLancees;

  /// Pièces encore en fabrication (diminue quand une partie seulement est à reprendre).
  int pieces;
  int etape;
  final DateTime? lance;
  DateTime? termine;

  /// Jour où le lot doit être fini (facultatif).
  DateTime? prevu;
  final List<ConsommationLot> consommations;
  final List<ControleQualite> controles;
  final List<PassageEtape> passages;

  LotAtelier({
    required this.id,
    required this.motif,
    required this.artisan,
    required this.pieces,
    int? piecesLancees,
    this.longueur = '4 yards',
    this.cuve = '',
    this.pieceId,
    required this.etape,
    this.lance,
    this.termine,
    this.prevu,
    List<ConsommationLot>? consommations,
    List<ControleQualite>? controles,
    List<PassageEtape>? passages,
  })  : piecesLancees = piecesLancees ?? pieces,
        consommations = consommations ?? [],
        controles = controles ?? [],
        passages = passages ?? [];

  bool get estTermine => etape >= etapeTermine;
  /// En retard à partir du lendemain du jour prévu.
  bool get enRetard {
    final p = prevu;
    if (p == null || estTermine) return false;
    final n = DateTime.now();
    return DateTime(p.year, p.month, p.day).isBefore(DateTime(n.year, n.month, n.day));
  }

  int get conformes => controles.fold(0, (s, c) => s + c.conformes);
  int get rebuts => controles.fold(0, (s, c) => s + c.rebuts);

  static int yardsDe(String longueur) => int.tryParse(longueur.split(' ').first) ?? 0;

  String get taille => '$pieces pièce${pieces > 1 ? 's' : ''} · $longueur';

  Map<String, Object?> versLigne(int ordre) => {
        'id': id,
        'motif': motif,
        'artisan': artisan,
        'metres': (pieces * yardsDe(longueur) * 0.9144).round(),
        'etape': etape,
        'ordre': ordre,
        'longueur': longueur,
        'cuve': cuve,
        'piece_id': pieceId,
        'pieces': pieces,
        'pieces_lancees': piecesLancees,
        'lance': lance?.millisecondsSinceEpoch,
        'termine': termine?.millisecondsSinceEpoch,
        'prevu': prevu?.millisecondsSinceEpoch,
        'consommations': jsonEncode([for (final c in consommations) c.versJson()]),
        'controles': jsonEncode([for (final c in controles) c.versJson()]),
        'passages': jsonEncode([for (final p in passages) [p.etape, p.date.millisecondsSinceEpoch]]),
      };

  static LotAtelier depuisLigne(Map<String, Object?> l) {
    DateTime? date(String k) => l[k] == null ? null : DateTime.fromMillisecondsSinceEpoch(l[k] as int);
    List<dynamic> liste(String k) => jsonDecode((l[k] as String?) ?? '[]') as List;
    final longueur = (l['longueur'] as String?) ?? '4 yards';
    // Avant la version 4, seul le métrage était connu : on en déduit le nombre de pièces de 4 yards.
    final pieces = (l['pieces'] as int?) ?? max(1, ((l['metres'] as int) / 0.9144 / 4).round());
    return LotAtelier(
      id: l['id'] as String,
      motif: l['motif'] as String,
      artisan: l['artisan'] as String,
      etape: l['etape'] as int,
      longueur: longueur,
      cuve: (l['cuve'] as String?) ?? '',
      pieceId: l['piece_id'] as String?,
      pieces: pieces,
      piecesLancees: (l['pieces_lancees'] as int?) ?? pieces,
      lance: date('lance'),
      termine: date('termine'),
      prevu: date('prevu'),
      consommations: [for (final c in liste('consommations')) ConsommationLot.depuisJson(c as Map<String, dynamic>)],
      controles: [for (final c in liste('controles')) ControleQualite.depuisJson(c as Map<String, dynamic>)],
      passages: [for (final p in liste('passages')) (etape: p[0] as int, date: DateTime.fromMillisecondsSinceEpoch(p[1] as int))],
    );
  }
}

/// Cuve de teinture suivie par l'atelier. Niveau et température restent vides
/// tant que personne ne les a relevés.
class CuveTeinture {
  static const etats = ['Prête', 'En préparation', 'À recharger', 'Vide'];
  static const couleurs = [0xFF283593, 0xFFA23E18, 0xFF059669, 0xFFE0A100, 0xFF6D4C41, 0xFF6A1B9A];

  final String id;
  String nom;
  int couleur;
  String etat;
  int? niveau; // %
  int? temperature; // °C
  DateTime? releve;
  CuveTeinture({required this.id, required this.nom, required this.couleur, this.etat = 'En préparation', this.niveau, this.temperature, this.releve});

  Map<String, Object?> versLigne() => {
        'id': id,
        'nom': nom,
        'couleur': couleur,
        'etat': etat,
        'niveau': niveau,
        'temperature': temperature,
        'releve': releve?.millisecondsSinceEpoch,
      };

  static CuveTeinture depuisLigne(Map<String, Object?> l) => CuveTeinture(
        id: l['id'] as String,
        nom: l['nom'] as String,
        couleur: l['couleur'] as int,
        etat: l['etat'] as String,
        niveau: l['niveau'] as int?,
        temperature: l['temperature'] as int?,
        releve: l['releve'] == null ? null : DateTime.fromMillisecondsSinceEpoch(l['releve'] as int),
      );
}

/// Entrée ou sortie de stock, gardée pour savoir d'où vient chaque quantité.
class MouvementStock {
  static const matiere = 'matiere';
  static const piece = 'piece';

  final DateTime date;
  final String type;
  final String articleId;
  final String libelle;
  final double quantite; // positive : entrée ; négative : sortie
  final String unite;
  final String motif;
  const MouvementStock({
    required this.date,
    required this.type,
    required this.articleId,
    required this.libelle,
    required this.quantite,
    required this.unite,
    required this.motif,
  });

  Map<String, Object?> versLigne() => {
        'date': date.millisecondsSinceEpoch,
        'type': type,
        'article_id': articleId,
        'libelle': libelle,
        'quantite': quantite,
        'unite': unite,
        'motif': motif,
      };

  static MouvementStock depuisLigne(Map<String, Object?> l) => MouvementStock(
        date: DateTime.fromMillisecondsSinceEpoch(l['date'] as int),
        type: l['type'] as String,
        articleId: l['article_id'] as String,
        libelle: l['libelle'] as String,
        quantite: (l['quantite'] as num).toDouble(),
        unite: l['unite'] as String,
        motif: l['motif'] as String,
      );
}

/// « 12 », « 3,5 », « 0,25 » : deux décimales au plus, sans zéro inutile.
String formaterQuantite(double v) {
  final s = v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  return s.replaceAll('.', ',');
}
