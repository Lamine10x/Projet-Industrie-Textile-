import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import '../widgets/jcoco_visuels.dart';
import '../models/lot_atelier.dart';
import '../models/reservation_atelier.dart';
import 'agenda_service.dart';
import 'rappels_service.dart';
import '../core/constants/paiement_config.dart';
import '../data/depot_atelier.dart';

export '../models/lot_atelier.dart';

class PieceBatik {
  final String id;
  String nom;
  String motif;
  String longueur;
  int stock;
  int prixUnitaire;
  String imageUri; // image intégrée (assets/…) ou photo prise avec le téléphone
  String etiquette; // Bestseller, Artisanat, Édition, Prestige…
  int seuilAlerte;

  PieceBatik({
    required this.id,
    required this.nom,
    required this.motif,
    required this.longueur,
    required this.stock,
    required this.prixUnitaire,
    String? statut, // conservé pour compatibilité, l'état est calculé
    required this.imageUri,
    this.etiquette = 'Artisanat',
    this.seuilAlerte = 5,
  });

  bool get photoLocale => !imageUri.startsWith('assets/');
  bool get enAlerte => stock <= seuilAlerte;

  String get etatStock {
    if (stock == 0) return 'Rupture';
    if (stock <= (seuilAlerte / 2).ceil()) return 'Rupture proche';
    if (stock <= seuilAlerte) return 'Seuil bas';
    return 'Optimum';
  }

  /// Nombre de yards de la pièce (« 4 yards » → 4 ; « Rouleau » → 0).
  int get yards => int.tryParse(longueur.split(' ').first) ?? 0;

  Map<String, Object?> versLigne(int ordre) => {
        'id': id,
        'nom': nom,
        'motif': motif,
        'longueur': longueur,
        'prix': prixUnitaire,
        'stock': stock,
        'etiquette': etiquette,
        'image': imageUri,
        'seuil': seuilAlerte,
        'ordre': ordre,
      };

  static PieceBatik depuisLigne(Map<String, Object?> l) => PieceBatik(
        id: l['id'] as String,
        nom: l['nom'] as String,
        motif: (l['motif'] as String?) ?? '',
        longueur: (l['longueur'] as String?) ?? '4 yards',
        stock: l['stock'] as int,
        prixUnitaire: (l['prix'] as int?) ?? 0,
        imageUri: (l['image'] as String?) ?? AppImages.pontonIndigoOcre,
        etiquette: (l['etiquette'] as String?) ?? 'Artisanat',
        seuilAlerte: (l['seuil'] as int?) ?? 5,
      );
}

/// Catégories de matières premières (icône et couleur associées).
class CategorieMatiere {
  final String id;
  final String libelle;
  final IconData icone;
  final Color couleur;
  const CategorieMatiere(this.id, this.libelle, this.icone, this.couleur);

  static const tissu = CategorieMatiere('tissu', 'Tissu', Icons.texture, Color(0xFF8D6E63));
  static const cire = CategorieMatiere('cire', 'Cire', Icons.water_drop, Color(0xFFE0A100));
  static const pigment = CategorieMatiere('pigment', 'Pigment / teinture', Icons.palette, Color(0xFF283593));
  static const autre = CategorieMatiere('autre', 'Autre consommable', Icons.inventory_2, Color(0xFF546E7A));
  static const toutes = [tissu, cire, pigment, autre];

  static CategorieMatiere parId(String? id) => toutes.firstWhere((c) => c.id == id, orElse: () => autre);
}

/// Matière première suivie contre les ruptures (tissu Uniwax, cire, pigments).
class MatierePremiere {
  final String id;
  String nom;
  String unite;
  double seuil;
  String fournisseur;
  String categorie;
  double quantite;

  MatierePremiere({
    required this.id,
    required this.nom,
    required this.unite,
    required this.seuil,
    required this.fournisseur,
    this.categorie = 'autre',
    required this.quantite,
  });

  IconData get icone => CategorieMatiere.parId(categorie).icone;
  Color get couleur => CategorieMatiere.parId(categorie).couleur;

  Map<String, Object?> versLigne(int ordre) => {
        'id': id,
        'nom': nom,
        'unite': unite,
        'seuil': seuil,
        'quantite': quantite,
        'fournisseur': fournisseur,
        'categorie': categorie,
        'ordre': ordre,
      };

  static MatierePremiere depuisLigne(Map<String, Object?> l) => MatierePremiere(
        id: l['id'] as String,
        nom: l['nom'] as String,
        unite: (l['unite'] as String?) ?? 'unités',
        seuil: ((l['seuil'] as num?) ?? 1).toDouble(),
        fournisseur: (l['fournisseur'] as String?) ?? '',
        categorie: (l['categorie'] as String?) ?? 'autre',
        quantite: (l['quantite'] as num).toDouble(),
      );

  /// Niveau rapporté au seuil de sécurité (1 = seuil atteint).
  double get ratio => seuil == 0 ? 1 : quantite / seuil;

  String get etat {
    if (ratio >= 1) return 'OPTIMAL';
    if (ratio < 0.3) return 'CRITIQUE';
    if (ratio < 0.45) return 'URGENT';
    return 'SURVEILLANCE';
  }

  String formater(double v) => formaterQuantite(v);
}

class LignePanier {
  final PieceBatik piece;
  int quantite;

  LignePanier({required this.piece, this.quantite = 1});

  int get total => piece.prixUnitaire * quantite;
}

class AppState extends ChangeNotifier {
  /// Instance unique, chargée au démarrage depuis la base locale.
  static final AppState instance = AppState();

  // ---------------------------------------------------------------------------
  // PERSISTANCE LOCALE (SQLite)
  // ---------------------------------------------------------------------------
  DepotAtelier? _depot;
  DepotAtelier? get depot => _depot;
  final List<Vente> ventes = [];

  /// Branche la base locale : au premier lancement, enregistre les données
  /// de départ ; ensuite, recharge tout ce qui a été sauvegardé.
  Future<void> brancherDepot(DepotAtelier depot) async {
    _depot = depot;
    if (!await depot.estInitialise()) {
      for (var i = 0; i < pieces.length; i++) {
        await depot.sauverPiece(pieces[i].versLigne(i));
      }
      for (var i = 0; i < matieres.length; i++) {
        await depot.sauverMatiereComplete(matieres[i].versLigne(i));
      }
      await _sauverLots();
      for (final r in reservations) {
        await depot.sauverReservation(r);
      }
      await depot.ecrireMeta('compteur_lots', '$_compteurLots');
      await depot.ecrireMeta('compteur_resa', '$_compteurResa');
      await depot.marquerInitialise();
    } else {
      await _chargerCatalogue(depot);
      final tous = await depot.chargerLots();
      lots
        ..clear()
        ..addAll(tous.where((l) => !l.estTermine));
      lotsTermines
        ..clear()
        ..addAll(tous.where((l) => l.estTermine));
      reservations
        ..clear()
        ..addAll(await depot.chargerReservations());
      _compteurLots = int.tryParse(await depot.lireMeta('compteur_lots') ?? '') ?? _compteurLots;
      _compteurResa = int.tryParse(await depot.lireMeta('compteur_resa') ?? '') ?? _compteurResa;
    }
    tutosVus
      ..clear()
      ..addAll((await depot.lireMeta('tutos_vus') ?? '').split(',').where((e) => e.isNotEmpty));
    ventes
      ..clear()
      ..addAll(await depot.chargerVentes());
    mouvements
      ..clear()
      ..addAll(await depot.chargerMouvements());
    cuves
      ..clear()
      ..addAll(await depot.chargerCuves());
    objectifs
      ..clear()
      ..addAll((jsonDecode(await depot.lireMeta('objectifs_mois') ?? '{}') as Map).cast<String, int>());
    for (final mode in const ['wave', 'orange', 'moov']) {
      PaiementConfig.definir(mode, await depot.lireMeta('compte_$mode') ?? '');
    }
    notifyListeners();
  }

  /// Recharge pièces et matières. Une ligne sans description (base v1 migrée)
  /// est complétée avec le catalogue par défaut puis réenregistrée.
  Future<void> _chargerCatalogue(DepotAtelier depot) async {
    final defautsPieces = {for (final p in pieces) p.id: p};
    final lp = await depot.lignesPieces();
    final nouvellesPieces = <PieceBatik>[];
    for (final l in lp) {
      if (l['nom'] != null) {
        nouvellesPieces.add(PieceBatik.depuisLigne(l));
      } else if (defautsPieces[l['id']] != null) {
        nouvellesPieces.add(defautsPieces[l['id']]!..stock = l['stock'] as int);
      }
    }
    pieces
      ..clear()
      ..addAll(nouvellesPieces);

    final defautsMatieres = {for (final m in matieres) m.id: m};
    final lm = await depot.lignesMatieres();
    final nouvellesMatieres = <MatierePremiere>[];
    for (final l in lm) {
      if (l['nom'] != null) {
        nouvellesMatieres.add(MatierePremiere.depuisLigne(l));
      } else if (defautsMatieres[l['id']] != null) {
        nouvellesMatieres.add(defautsMatieres[l['id']]!..quantite = (l['quantite'] as num).toDouble());
      }
    }
    matieres
      ..clear()
      ..addAll(nouvellesMatieres);

    // Complète les lignes migrées depuis la version 1.
    if (lp.any((l) => l['nom'] == null) || lm.any((l) => l['nom'] == null)) {
      await _sauverCatalogue();
    }
  }

  Future<void> _sauverCatalogue() async {
    final d = _depot;
    if (d == null) return;
    for (var i = 0; i < pieces.length; i++) {
      await d.sauverPiece(pieces[i].versLigne(i));
    }
    for (var i = 0; i < matieres.length; i++) {
      await d.sauverMatiereComplete(matieres[i].versLigne(i));
    }
  }

  // ---------------------------------------------------------------------------
  // CATALOGUE MODIFIABLE (pièces finies et matières premières)
  // ---------------------------------------------------------------------------

  String nouvelId(String prefixe) => '$prefixe-${DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase()}';

  /// [stockAvant] : stock avant la saisie, pour garder une trace de la correction.
  void enregistrerPiece(PieceBatik p, {int? stockAvant}) {
    final nouvelle = !pieces.contains(p);
    if (nouvelle) pieces.add(p);
    if (stockAvant != null) _mouvementPiece(p, p.stock - stockAvant, nouvelle ? 'Stock de départ' : 'Correction manuelle');
    final ordre = pieces.indexOf(p);
    _persister((d) => d.sauverPiece(p.versLigne(ordre)));
    notifyListeners();
  }

  void supprimerPiece(PieceBatik p) {
    _mouvementPiece(p, -p.stock, 'Retirée du catalogue', alerte: false);
    pieces.remove(p);
    panier.removeWhere((l) => l.piece == p);
    _persister((d) => d.supprimerPiece(p.id));
    notifyListeners();
  }

  void enregistrerMatiere(MatierePremiere m, {double? quantiteAvant}) {
    final nouvelle = !matieres.contains(m);
    if (nouvelle) matieres.add(m);
    if (quantiteAvant != null) _mouvementMatiere(m, m.quantite - quantiteAvant, nouvelle ? 'Stock de départ' : 'Correction manuelle');
    final ordre = matieres.indexOf(m);
    _persister((d) => d.sauverMatiereComplete(m.versLigne(ordre)));
    notifyListeners();
  }

  void supprimerMatiere(MatierePremiere m) {
    _mouvementMatiere(m, -m.quantite, 'Matière supprimée');
    matieres.remove(m);
    _persister((d) => d.supprimerMatiere(m.id));
    notifyListeners();
  }

  /// Exécute une écriture en base sans bloquer l'interface.
  // ---------------------------------------------------------------------------
  // TUTORIELS SUIVIS
  // ---------------------------------------------------------------------------
  final Set<String> tutosVus = {};

  void marquerTutoVu(String id) {
    if (!tutosVus.add(id)) return;
    final valeur = tutosVus.join(',');
    _persister((d) => d.ecrireMeta('tutos_vus', valeur));
    notifyListeners();
  }

  void _persister(Future<void> Function(DepotAtelier d) action) {
    final d = _depot;
    if (d == null) return;
    Future<void> executer() async {
      try {
        await action(d);
      } catch (e) {
        debugPrint('Sauvegarde locale impossible : $e');
      }
    }

    executer();
  }

  Future<void> _sauverLots() async => _depot?.sauverLots([
        for (final (i, l) in [...lots, ...lotsTermines].indexed) l.versLigne(i),
      ]);

  // ---------------------------------------------------------------------------
  // VENTES (caisse)
  // ---------------------------------------------------------------------------

  /// Enregistre la vente du panier, décrémente le stock et sauvegarde.
  Vente enregistrerVente({required String mode, String telephoneClient = '', String nomClient = '', String reference = '', int? especesRecues}) {
    final now = DateTime.now();
    final vente = Vente(
      id: 'V-${now.millisecondsSinceEpoch}',
      date: now,
      total: totalCaisse,
      mode: mode,
      regime: tarifRegime,
      telephoneClient: telephoneClient,
      nomClient: nomClient,
      numero: _prochainNumeroRecu(now.year),
      reference: reference,
      especesRecues: especesRecues,
      lignes: [
        for (final l in panier) LigneVente(pieceId: l.piece.id, libelle: l.piece.nom, quantite: l.quantite, prixUnitaire: l.piece.prixUnitaire),
      ],
    );
    for (final l in panier) {
      final avant = l.piece.stock;
      l.piece.stock = (avant - l.quantite).clamp(0, 1 << 31);
      _mouvementPiece(l.piece, l.piece.stock - avant, tarifRegime == 'gros' ? 'Vente en gros' : 'Vente au détail');
      final p = l.piece;
      _persister((d) => d.sauverStockPiece(p.id, p.stock));
    }
    ventes.insert(0, vente);
    _persister((d) => d.enregistrerVente(vente));
    notifyListeners();
    return vente;
  }

  /// Numéros qui se suivent dans l'année : JC-2027-0001, JC-2027-0002…
  String _prochainNumeroRecu(int annee) {
    final prefixe = 'JC-$annee-';
    final dernier = ventes
        .where((v) => v.numero?.startsWith(prefixe) ?? false)
        .map((v) => int.tryParse(v.numero!.substring(prefixe.length)) ?? 0)
        .fold(0, (a, b) => a > b ? a : b);
    return '$prefixe${'${dernier + 1}'.padLeft(4, '0')}';
  }

  /// Reçu ou facture qui utilise déjà cette référence (un SMS ne sert qu'une fois).
  String? recuAvecReference(String reference) {
    for (final v in ventes) {
      if (v.reference == reference) return v.numeroRecu;
    }
    for (final r in reservations) {
      if (r.referencePaiement.split(' / ').contains(reference)) return r.numeroFacture;
    }
    return null;
  }

  void confirmerPaiementVente(Vente v, String reference) {
    v.reference = reference;
    _persister((d) => d.sauverReferenceVente(v));
    notifyListeners();
  }

  List<Vente> get ventesAVerifier => ventes.where((v) => v.aVerifier).toList();

  /// Enregistre le compte marchand de l'atelier (Wave, Orange Money ou Moov).
  void definirComptePaiement(String mode, String compte) {
    PaiementConfig.definir(mode, compte);
    _persister((d) => d.ecrireMeta('compte_$mode', compte));
    notifyListeners();
  }

  List<Vente> get ventesDuJour {
    final n = DateTime.now();
    return ventes.where((v) => v.date.year == n.year && v.date.month == n.month && v.date.day == n.day).toList();
  }

  int get recetteDuJour => ventesDuJour.fold(0, (s, v) => s + v.total);
  int get piecesGrosDuJour => ventesDuJour.where((v) => v.regime == 'gros').fold(0, (s, v) => s + v.nombrePieces);
  int get piecesDetailDuJour => ventesDuJour.where((v) => v.regime != 'gros').fold(0, (s, v) => s + v.nombrePieces);

  // Navigation active : 0 = Dashboard, 1 = Stocks, 2 = Atelier, 3 = Ventes
  int activeTab = 0;

  void setActiveTab(int index) {
    activeTab = index;
    notifyListeners();
  }

  // Étape sélectionnée dans le pipeline Atelier (1 à 5)
  int activePipelineStep = 3;

  void setActivePipelineStep(int step) {
    activePipelineStep = step;
    notifyListeners();
  }

  // Régime tarifaire Caisse : 'detail' ou 'gros' (-25%)
  String tarifRegime = 'detail';

  void setTarifRegime(String regime) {
    tarifRegime = regime;
    notifyListeners();
  }

  // Panier caisse
  final List<LignePanier> panier = [];

  void ajouterAuPanier(PieceBatik piece) {
    final idx = panier.indexWhere((p) => p.piece.id == piece.id);
    if (idx >= 0) {
      panier[idx].quantite++;
    } else {
      panier.add(LignePanier(piece: piece, quantite: 1));
    }
    notifyListeners();
  }

  void retirerDuPanier(PieceBatik piece) {
    final idx = panier.indexWhere((p) => p.piece.id == piece.id);
    if (idx >= 0) {
      if (panier[idx].quantite > 1) {
        panier[idx].quantite--;
      } else {
        panier.removeAt(idx);
      }
      notifyListeners();
    }
  }

  void viderPanier() {
    panier.clear();
    notifyListeners();
  }

  int get sousTotalCaisse => panier.fold(0, (sum, i) => sum + i.total);
  int get totalCaisse {
    if (tarifRegime == 'gros' && panier.fold(0, (sum, i) => sum + i.quantite) >= 3) {
      return (sousTotalCaisse * 0.75).round();
    }
    return sousTotalCaisse;
  }

  // Lots en cours dans le pipeline de fabrication
  static const List<String> nomsEtapes = ['Prépa', 'Cirage', 'Cuves', 'Séchage', 'Finition'];

  final List<LotAtelier> lots = [
    LotAtelier(id: '#BTK-2026-042', motif: 'Pagne Océan Bassam', artisan: 'Koffi Aya', pieces: 30, etape: 3),
    LotAtelier(id: '#BTK-2026-043', motif: 'Liane de Bassam (Awa K.)', artisan: 'Yao Kouassi', pieces: 10, etape: 2),
    LotAtelier(id: '#BTK-2026-044', motif: 'Soleil de Sassandra', artisan: 'Fatou Koné', pieces: 4, pieceId: '#BTK-SAV-03', etape: 4),
    LotAtelier(id: '#BTK-2026-045', motif: 'Terres d’Ivoire & Ocre', artisan: 'Kouamé Brou', pieces: 6, pieceId: '#BTK-OCR-02', etape: 1),
  ];

  List<LotAtelier> lotsALEtape(int etape) => lots.where((l) => l.etape == etape).toList();

  int _compteurLots = 46;

  /// Lots contrôlés et terminés, du plus récent au plus ancien.
  final List<LotAtelier> lotsTermines = [];

  PieceBatik? pieceParId(String? id) => pieces.where((p) => p.id == id).firstOrNull;

  static double _arrondi(double v) => (v * 1000).round() / 1000;

  // ---- Cuves de teinture
  final List<CuveTeinture> cuves = [
    CuveTeinture(id: 'CUVE-1', nom: 'Indigo', couleur: 0xFF283593),
    CuveTeinture(id: 'CUVE-2', nom: 'Ocre', couleur: 0xFFA23E18),
    CuveTeinture(id: 'CUVE-3', nom: 'Vert savane', couleur: 0xFF059669),
  ];

  CuveTeinture? cuveParId(String id) => cuves.where((c) => c.id == id).firstOrNull;

  /// Lots qui trempent en ce moment dans cette cuve.
  List<LotAtelier> lotsDansCuve(CuveTeinture c) => lotsALEtape(LotAtelier.etapeReprise).where((l) => l.cuve == c.id).toList();

  void enregistrerCuve(CuveTeinture c) {
    if (!cuves.contains(c)) cuves.add(c);
    _persister((d) => d.sauverCuve(c));
    notifyListeners();
  }

  void supprimerCuve(CuveTeinture c) {
    cuves.remove(c);
    _persister((d) => d.supprimerCuve(c.id));
    notifyListeners();
  }

  void affecterCuve(LotAtelier lot, String cuveId) {
    lot.cuve = cuveId;
    _persister((_) => _sauverLots());
    notifyListeners();
  }

  void planifierLot(LotAtelier lot, DateTime? prevu) {
    lot.prevu = prevu;
    _persister((_) => _sauverLots());
    notifyListeners();
  }

  List<LotAtelier> get lotsEnRetard => lots.where((l) => l.enRetard).toList();

  /// Efface un lot terminé de l'historique, sans toucher aux stocks.
  void effacerLotTermine(LotAtelier lot) {
    if (!lotsTermines.remove(lot)) return;
    _persister((_) => _sauverLots());
    notifyListeners();
  }

  List<String> get artisansConnus => {
        for (final l in [...lots, ...lotsTermines]) l.artisan,
      }.take(8).toList();

  /// Matières à prévoir : le tissu selon la taille ; le reste d'après le dernier
  /// lot de la même pièce (aucune recette n'est inventée).
  Map<String, double> matieresProposees(PieceBatik piece, int nombre) {
    final prevu = <String, double>{};
    final anciens = [...lots, ...lotsTermines].where((l) => l.pieceId == piece.id && l.consommations.isNotEmpty && l.lance != null).toList()
      ..sort((a, b) => b.lance!.compareTo(a.lance!));
    if (anciens.isNotEmpty) {
      final dernier = anciens.first;
      for (final c in dernier.consommations) {
        prevu[c.matiereId] = _arrondi(c.quantite / dernier.piecesLancees * nombre);
      }
      return prevu;
    }
    if (piece.yards == 0) return prevu;
    for (final m in matieres.where((m) => m.categorie == 'tissu')) {
      final unite = m.unite.toLowerCase().trim();
      final yards = (piece.yards * nombre).toDouble();
      if (unite.startsWith('yard')) {
        prevu[m.id] = yards;
      } else if (unite == 'm' || unite.startsWith('mètre') || unite.startsWith('metre')) {
        prevu[m.id] = _arrondi(yards * 0.9144);
      } else {
        continue;
      }
      break; // un seul tissu par lot est proposé
    }
    return prevu;
  }

  /// Lance un lot à l'étape 1 et retire du stock les matières utilisées.
  LotAtelier lancerLot({
    required PieceBatik piece,
    required int pieces,
    required String artisan,
    String cuve = '',
    DateTime? prevu,
    List<ConsommationLot> consommations = const [],
  }) {
    final parId = {for (final m in matieres) m.id: m};
    for (final c in consommations) {
      final m = parId[c.matiereId];
      if (m == null || c.quantite > m.quantite + 0.0001) throw StateError('Stock insuffisant : ${c.nom}');
    }
    final maintenant = DateTime.now();
    final lot = LotAtelier(
      id: '#BTK-${maintenant.year}-${(_compteurLots++).toString().padLeft(3, '0')}',
      motif: piece.nom,
      artisan: artisan,
      pieces: pieces,
      longueur: piece.longueur,
      cuve: cuve,
      pieceId: piece.id,
      etape: 1,
      lance: maintenant,
      prevu: prevu,
      consommations: [...consommations],
      passages: [(etape: 1, date: maintenant)],
    );
    for (final c in consommations) {
      _bougerMatiere(parId[c.matiereId]!, -c.quantite, 'Lot ${lot.id}');
    }
    lots.insert(0, lot);
    activePipelineStep = 1;
    _persister((d) async {
      await _sauverLots();
      await d.ecrireMeta('compteur_lots', '$_compteurLots');
    });
    notifyListeners();
    return lot;
  }

  void _allerEtape(LotAtelier lot, int etape) {
    lot.etape = etape;
    lot.passages.add((etape: etape, date: DateTime.now()));
  }

  /// Fait passer le lot à l'étape suivante. La dernière étape se termine
  /// uniquement par un contrôle qualité ([controlerLot]).
  void validerEtape(LotAtelier lot) {
    if (lot.etape >= LotAtelier.etapeControle) return;
    _allerEtape(lot, lot.etape + 1);
    _majLots(lot.etape);
  }

  /// Corrige une étape validée par erreur.
  void revenirEtape(LotAtelier lot) {
    if (lot.etape <= 1 || lot.estTermine) return;
    _allerEtape(lot, lot.etape - 1);
    _majLots(lot.etape);
  }

  void _majLots(int etapeAffichee) {
    activePipelineStep = etapeAffichee;
    _persister((_) => _sauverLots());
    notifyListeners();
  }

  /// Enregistre le contrôle : les pièces conformes entrent en stock, celles à
  /// reprendre repartent en cuve, le lot se termine quand il n'en reste plus.
  void controlerLot(LotAtelier lot, ControleQualite c, {PieceBatik? piece}) {
    if (lot.etape != LotAtelier.etapeControle) throw StateError('Ce lot n’est pas à l’étape du contrôle.');
    if (c.controlees == 0) throw ArgumentError('Aucune pièce contrôlée');
    if (c.conformes > 0) {
      if (piece == null) throw ArgumentError('Pièce du catalogue requise');
      lot.pieceId = piece.id;
      piece.stock += c.conformes;
      _mouvementPiece(piece, c.conformes, 'Lot ${lot.id} contrôlé');
      _persister((d) => d.sauverStockPiece(piece.id, piece.stock));
    }
    lot.controles.add(c);
    if (c.reprises > 0) {
      lot.pieces = c.reprises;
      _allerEtape(lot, LotAtelier.etapeReprise);
    } else {
      lot.termine = c.date;
      _allerEtape(lot, LotAtelier.etapeTermine);
      lots.remove(lot);
      lotsTermines.insert(0, lot);
    }
    _majLots(c.reprises > 0 ? LotAtelier.etapeReprise : LotAtelier.etapeControle);
  }

  /// Supprime un lot jamais contrôlé ; à l'étape 1, rien n'est encore utilisé :
  /// les matières reviennent en stock.
  void annulerLot(LotAtelier lot) {
    if (lot.controles.isNotEmpty) return;
    if (lot.etape == 1) {
      for (final c in lot.consommations) {
        final m = matieres.where((m) => m.id == c.matiereId).firstOrNull;
        if (m != null) _bougerMatiere(m, c.quantite, 'Lot ${lot.id} supprimé');
      }
    }
    lots.remove(lot);
    _majLots(lot.etape);
  }

  // ---------------------------------------------------------------------------
  // MOUVEMENTS DE STOCK ET BILAN DU MOIS
  // ---------------------------------------------------------------------------
  final List<MouvementStock> mouvements = [];

  void _noterMouvement(MouvementStock m) {
    if (m.quantite == 0) return;
    mouvements.insert(0, m);
    _persister((d) => d.ajouterMouvement(m));
  }

  /// À appeler une fois le stock de la pièce mis à jour.
  void _mouvementPiece(PieceBatik p, int q, String motif, {bool alerte = true}) {
    _noterMouvement(MouvementStock(
        date: DateTime.now(), type: MouvementStock.piece, articleId: p.id, libelle: p.nom, quantite: q.toDouble(), unite: 'pcs', motif: motif));
    if (alerte && q < 0 && p.enAlerte && p.stock - q > p.seuilAlerte) {
      RappelsService.alerterStock(p.id, 'Stock bas : ${p.nom}', 'Il reste ${p.stock} pièce${p.stock > 1 ? 's' : ''} en ${p.longueur}. Pensez à lancer un lot.');
    }
  }

  void _mouvementMatiere(MatierePremiere m, double q, String motif) => _noterMouvement(MouvementStock(
      date: DateTime.now(), type: MouvementStock.matiere, articleId: m.id, libelle: m.nom, quantite: _arrondi(q), unite: m.unite, motif: motif));

  void _bougerMatiere(MatierePremiere m, double q, String motif) {
    final avant = m.quantite;
    m.quantite = max(0, _arrondi(avant + q));
    _mouvementMatiere(m, q, motif);
    if (avant >= m.seuil && m.quantite < m.seuil) {
      RappelsService.alerterStock(m.id, 'Stock bas : ${m.nom}', 'Il reste ${m.formater(m.quantite)} ${m.unite}, pour un seuil de ${m.formater(m.seuil)}. Pensez à en racheter.');
    }
    _persister((d) => d.sauverMatiere(m.id, m.quantite));
  }

  /// Objectifs de pièces conformes, par mois (« 2027-01 » → 80), fixés par le gérant.
  final Map<String, int> objectifs = {};

  static String cleMois(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';

  int? objectifDe(DateTime mois) => objectifs[cleMois(mois)];

  void definirObjectif(DateTime mois, int? n) {
    if (n == null || n <= 0) {
      objectifs.remove(cleMois(mois));
    } else {
      objectifs[cleMois(mois)] = n;
    }
    _persister((d) => d.ecrireMeta('objectifs_mois', jsonEncode(objectifs)));
    notifyListeners();
  }

  List<ControleQualite> controlesDe(DateTime mois) => [
        for (final l in [...lots, ...lotsTermines])
          for (final c in l.controles)
            if (c.date.year == mois.year && c.date.month == mois.month) c,
      ];

  List<ControleQualite> get controlesDuMois => controlesDe(DateTime.now());

  int piecesConformes(DateTime mois) => controlesDe(mois).fold(0, (t, c) => t + c.conformes);

  /// Mois de la saison de production (janvier à juin) : celle en cours, sinon la prochaine.
  static List<DateTime> moisDeSaison([DateTime? maintenant]) {
    final n = maintenant ?? DateTime.now();
    final annee = n.month <= 6 ? n.year : n.year + 1;
    return [for (var m = 1; m <= 6; m++) DateTime(annee, m)];
  }

  /// Stock de pièces finies par taille, de la plus courte à la plus longue.
  Map<String, int> get stockParTaille {
    final r = <String, int>{};
    for (final p in pieces) {
      r[p.longueur] = (r[p.longueur] ?? 0) + p.stock;
    }
    int rang(String t) => LotAtelier.yardsDe(t) == 0 ? 1 << 20 : LotAtelier.yardsDe(t);
    return {for (final t in r.keys.toList()..sort((a, b) => rang(a).compareTo(rang(b)))) t: r[t]!};
  }

  // ---------------------------------------------------------------------------
  // ATELIERS CLIENTS (réservations, rappels, factures)
  // ---------------------------------------------------------------------------

  /// Sous-onglet de l'Atelier : 0 = Production, 1 = Ateliers clients.
  int sousOngletAtelier = 0;

  void setSousOngletAtelier(int i) {
    sousOngletAtelier = i;
    notifyListeners();
  }

  final List<ReservationAtelier> reservations = _exemplesReservations();

  static List<ReservationAtelier> _exemplesReservations() {
    final now = DateTime.now();
    DateTime jour(int decalage, int h, [int m = 0]) => DateTime(now.year, now.month, now.day + decalage, h, m);
    return [
      ReservationAtelier(
        id: 'RES-0001',
        client: 'Famille Martin (touristes)',
        telephone: '+33 6 12 34 56 78',
        debut: jour(1, 10),
        adultes: 2,
        enfants: 2,
        formule: CatalogueFormules.tampons,
        source: 'Instagram',
        statut: StatutReservation.confirmee,
        acompte: 20000,
        notes: '2 enfants (8 et 11 ans). Souhaitent repartir avec leur pagne.',
        materielPrepare: {'Tampons en bois (jeu complet)'},
      ),
      ReservationAtelier(
        id: 'RES-0002',
        client: 'Groupe Lycée Sainte-Marie',
        telephone: '07 08 09 10 11',
        debut: jour(4, 9, 30),
        adultes: 2,
        enfants: 10,
        formule: CatalogueFormules.tieDye,
        lieu: 'Plage · Bamboo blanc',
        source: 'Site vitrine',
        statut: StatutReservation.demandee,
        remisePourcent: 10,
      ),
      ReservationAtelier(
        id: 'RES-0003',
        client: 'Styliste Awa K.',
        telephone: '+225 07 00 00 00 01',
        debut: jour(8, 15),
        adultes: 2,
        formule: CatalogueFormules.peinture,
        source: 'WhatsApp',
        statut: StatutReservation.confirmee,
        acompte: 10000,
        supplements: [LigneFacture('Pagne 4 yards supplémentaire', 35000)],
      ),
    ];
  }

  List<ReservationAtelier> reservationsDuJour(DateTime d) {
    final l = reservations.where((r) => r.debut.year == d.year && r.debut.month == d.month && r.debut.day == d.day).toList()
      ..sort((a, b) => a.debut.compareTo(b.debut));
    return l;
  }

  /// Prochain atelier à venir (non annulé, non terminé).
  ReservationAtelier? get prochainAtelier {
    final avenir = reservations
        .where((r) => r.fin.isAfter(DateTime.now()) && r.statut != StatutReservation.annulee && r.statut != StatutReservation.terminee)
        .toList()
      ..sort((a, b) => a.debut.compareTo(b.debut));
    return avenir.isEmpty ? null : avenir.first;
  }

  /// Identifiant de cet atelier, pour reconnaître ses événements dans un calendrier
  /// partagé. Il suit les sauvegardes ; null tant que la base n'est pas ouverte.
  Future<String?> identiteAtelier() async {
    final d = _depot;
    if (d == null) return null;
    final connue = await d.lireMeta('identite');
    if (connue != null) return connue;
    final nouvelle = List.generate(8, (_) => Random.secure().nextInt(16).toRadixString(16)).join();
    await d.ecrireMeta('identite', nouvelle);
    return nouvelle;
  }

  int _compteurResa = 4;
  String nouvelIdReservation() {
    final id = 'RES-${(_compteurResa++).toString().padLeft(4, '0')}';
    _persister((d) => d.ecrireMeta('compteur_resa', '$_compteurResa'));
    return id;
  }

  Future<int> enregistrerReservation(ReservationAtelier r) async {
    if (!reservations.contains(r)) reservations.add(r);
    _persister((d) => d.sauverReservation(r));
    notifyListeners();
    AgendaService.instance.synchroniser(r);
    return RappelsService.programmer(r);
  }

  Future<void> supprimerReservation(ReservationAtelier r) async {
    reservations.remove(r);
    _persister((d) => d.supprimerReservation(r.id));
    notifyListeners();
    AgendaService.instance.synchroniser(r);
    await RappelsService.annuler(r);
  }

  /// À appeler après toute modification d'une réservation (matériel, facture, statut…).
  void majReservation([ReservationAtelier? r]) {
    if (r != null) {
      _persister((d) => d.sauverReservation(r));
      AgendaService.instance.synchroniser(r);
    }
    notifyListeners();
  }

  // Matières premières (intrants) suivies contre les ruptures
  final List<MatierePremiere> matieres = [
    MatierePremiere(
      id: 'MAT-COTON',
      nom: 'Tissu Coton Brut',
      unite: 'yards',
      seuil: 50,
      quantite: 12,
      fournisseur: 'Uniwax · Adjamé',
      categorie: 'tissu',
    ),
    MatierePremiere(
      id: 'MAT-CIRE',
      nom: 'Cire d’abeille d’épargne',
      unite: 'kg',
      seuil: 8,
      quantite: 3.5,
      fournisseur: 'Adjamé / Bassam',
      categorie: 'cire',
    ),
    MatierePremiere(
      id: 'MAT-INDIGO',
      nom: 'Pigments Indigo Naturel',
      unite: 'flacons',
      seuil: 4,
      quantite: 2,
      fournisseur: 'Adjamé / Bassam',
      categorie: 'pigment',
    ),
  ];

  void enregistrerReception(MatierePremiere m, double quantiteRecue) {
    _bougerMatiere(m, quantiteRecue, 'Réception');
    notifyListeners();
  }

  // Liste des pièces finies du catalogue (Format 4 Yards phare)
  final List<PieceBatik> pieces = [
    PieceBatik(
      id: '#BTK-GEO-01',
      nom: 'Batik Géométrique Bassam',
      motif: 'Liane d’Indigo brut',
      longueur: '4 yards',
      stock: 14,
      prixUnitaire: 35000,
      statut: 'Optimum',
      imageUri: AppImages.pontonIndigoOcre,
      etiquette: 'Bestseller',
    ),
    PieceBatik(
      id: '#BTK-OCR-02',
      nom: 'Terres d’Ivoire & Ocre',
      motif: 'Écorce & Cire chaude',
      longueur: '4 yards',
      stock: 5,
      prixUnitaire: 38000,
      statut: 'Seuil bas',
      imageUri: AppImages.batikOiseaux,
      etiquette: 'Artisanat',
    ),
    PieceBatik(
      id: '#BTK-SAV-03',
      nom: 'Soleil de Sassandra',
      motif: 'Savane Dégradée',
      longueur: '4 yards',
      stock: 2,
      prixUnitaire: 42000,
      statut: 'Rupture proche',
      imageUri: AppImages.tiedyeJauneTurquoise,
      etiquette: 'Édition',
    ),
    PieceBatik(
      id: '#BTK-PRE-04',
      nom: 'Coupon Prestige Bassam (6Y)',
      motif: 'Canting d’Or Royal',
      longueur: '6 yards',
      stock: 8,
      prixUnitaire: 55000,
      statut: 'Optimum',
      imageUri: AppImages.turquoiseMotifs,
      etiquette: 'Prestige',
    ),
  ];
}
