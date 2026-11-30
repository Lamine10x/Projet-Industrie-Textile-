import 'package:flutter/material.dart';
import '../widgets/jcoco_visuels.dart';
import '../models/reservation_atelier.dart';
import 'rappels_service.dart';
import '../data/depot_atelier.dart';

class PieceBatik {
  final String id;
  final String nom;
  final String motif;
  final String longueur;
  int stock;
  final int prixUnitaire;
  final String statut;
  final String imageUri;
  final String etiquette; // Bestseller, Artisanat, Édition, Couture…

  PieceBatik({
    required this.id,
    required this.nom,
    required this.motif,
    required this.longueur,
    required this.stock,
    required this.prixUnitaire,
    required this.statut,
    required this.imageUri,
    this.etiquette = 'Artisanat',
  });
}

/// Matière première suivie contre les ruptures (tissu Uniwax, cire, pigments).
class MatierePremiere {
  final String id;
  final String nom;
  final String unite;
  final double seuil;
  final String fournisseur;
  final IconData icone;
  final Color couleur;
  double quantite;

  MatierePremiere({
    required this.id,
    required this.nom,
    required this.unite,
    required this.seuil,
    required this.fournisseur,
    required this.icone,
    required this.couleur,
    required this.quantite,
  });

  /// Niveau rapporté au seuil de sécurité (1 = seuil atteint).
  double get ratio => seuil == 0 ? 1 : quantite / seuil;

  String get etat {
    if (ratio >= 1) return 'OPTIMAL';
    if (ratio < 0.3) return 'CRITIQUE';
    if (ratio < 0.45) return 'URGENT';
    return 'SURVEILLANCE';
  }

  String formater(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1).replaceAll('.', ',');
}

/// Lot en fabrication dans le pipeline (étapes 1 à 5).
class LotAtelier {
  final String id;
  final String motif;
  final String artisan;
  final int metres;
  int etape;

  LotAtelier({required this.id, required this.motif, required this.artisan, required this.metres, required this.etape});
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
  final List<Vente> ventes = [];

  /// Branche la base locale : au premier lancement, enregistre les données
  /// de départ ; ensuite, recharge tout ce qui a été sauvegardé.
  Future<void> brancherDepot(DepotAtelier depot) async {
    _depot = depot;
    if (!await depot.estInitialise()) {
      for (final p in pieces) {
        await depot.sauverStockPiece(p.id, p.stock);
      }
      for (final m in matieres) {
        await depot.sauverMatiere(m.id, m.quantite);
      }
      await _sauverLots();
      for (final r in reservations) {
        await depot.sauverReservation(r);
      }
      await depot.ecrireMeta('compteur_lots', '$_compteurLots');
      await depot.ecrireMeta('compteur_resa', '$_compteurResa');
      await depot.marquerInitialise();
    } else {
      final stocks = await depot.stocksPieces();
      for (final p in pieces) {
        p.stock = stocks[p.id] ?? p.stock;
      }
      final quantites = await depot.quantitesMatieres();
      for (final m in matieres) {
        m.quantite = quantites[m.id] ?? m.quantite;
      }
      lots
        ..clear()
        ..addAll((await depot.chargerLots()).map((l) => LotAtelier(id: l.id, motif: l.motif, artisan: l.artisan, metres: l.metres, etape: l.etape)));
      reservations
        ..clear()
        ..addAll(await depot.chargerReservations());
      _compteurLots = int.tryParse(await depot.lireMeta('compteur_lots') ?? '') ?? _compteurLots;
      _compteurResa = int.tryParse(await depot.lireMeta('compteur_resa') ?? '') ?? _compteurResa;
    }
    ventes
      ..clear()
      ..addAll(await depot.chargerVentes(depuis: DateTime.now().subtract(const Duration(days: 90))));
    notifyListeners();
  }

  /// Exécute une écriture en base sans bloquer l'interface.
  void _persister(Future<void> Function(DepotAtelier d) action) {
    final d = _depot;
    if (d == null) return;
    action(d).catchError((Object e) => debugPrint('Sauvegarde locale impossible : $e'));
  }

  Future<void> _sauverLots() async => _depot?.sauverLots([
        for (final l in lots) LotEnregistre(l.id, l.motif, l.artisan, l.metres, l.etape),
      ]);

  // ---------------------------------------------------------------------------
  // VENTES (caisse)
  // ---------------------------------------------------------------------------

  /// Enregistre la vente du panier, décrémente le stock et sauvegarde.
  Vente enregistrerVente({required String mode, String telephoneClient = ''}) {
    final now = DateTime.now();
    final vente = Vente(
      id: 'V-${now.millisecondsSinceEpoch}',
      date: now,
      total: totalCaisse,
      mode: mode,
      regime: tarifRegime,
      telephoneClient: telephoneClient,
      lignes: [
        for (final l in panier) LigneVente(pieceId: l.piece.id, libelle: l.piece.nom, quantite: l.quantite, prixUnitaire: l.piece.prixUnitaire),
      ],
    );
    for (final l in panier) {
      l.piece.stock = (l.piece.stock - l.quantite).clamp(0, 1 << 31);
      final p = l.piece;
      _persister((d) => d.sauverStockPiece(p.id, p.stock));
    }
    ventes.insert(0, vente);
    _persister((d) => d.enregistrerVente(vente));
    notifyListeners();
    return vente;
  }

  List<Vente> get ventesDuJour {
    final n = DateTime.now();
    return ventes.where((v) => v.date.year == n.year && v.date.month == n.month && v.date.day == n.day).toList();
  }

  int get recetteDuJour => ventesDuJour.fold(0, (s, v) => s + v.total);
  int get piecesGrosDuJour => ventesDuJour.where((v) => v.regime == 'gros').fold(0, (s, v) => s + v.nombrePieces);
  int get piecesDetailDuJour => ventesDuJour.where((v) => v.regime != 'gros').fold(0, (s, v) => s + v.nombrePieces);

  // Navigation active : 0 = Dashboard, 1 = Stocks, 2 = Atelier, 3 = Ventes, 4 = Vitrine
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
    LotAtelier(id: '#BTK-2026-042', motif: 'Pagne Océan Bassam', artisan: 'Koffi Aya', metres: 120, etape: 3),
    LotAtelier(id: '#BTK-2026-043', motif: 'Liane de Bassam (Awa K.)', artisan: 'Yao Kouassi', metres: 40, etape: 2),
    LotAtelier(id: '#BTK-2026-044', motif: 'Soleil de Sassandra', artisan: 'Fatou Koné', metres: 16, etape: 4),
    LotAtelier(id: '#BTK-2026-045', motif: 'Terres d’Ivoire & Ocre', artisan: 'Kouamé Brou', metres: 24, etape: 1),
  ];

  List<LotAtelier> lotsALEtape(int etape) => lots.where((l) => l.etape == etape).toList();

  int _compteurLots = 46;

  /// Ajoute un nouveau lot à l'étape 1 (Prépa) et l'affiche dans le pipeline.
  LotAtelier lancerLot({required String motif, required String artisan, required int metres}) {
    final lot = LotAtelier(id: '#BTK-2026-${(_compteurLots++).toString().padLeft(3, '0')}', motif: motif, artisan: artisan, metres: metres, etape: 1);
    lots.insert(0, lot);
    activePipelineStep = 1;
    _persister((d) async {
      await _sauverLots();
      await d.ecrireMeta('compteur_lots', '$_compteurLots');
    });
    notifyListeners();
    return lot;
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
        participants: 4,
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
        participants: 12,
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
        participants: 2,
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
    return RappelsService.programmer(r);
  }

  Future<void> supprimerReservation(ReservationAtelier r) async {
    reservations.remove(r);
    _persister((d) => d.supprimerReservation(r.id));
    notifyListeners();
    await RappelsService.annuler(r);
  }

  /// À appeler après toute modification d'une réservation (matériel, facture, statut…).
  void majReservation([ReservationAtelier? r]) {
    if (r != null) _persister((d) => d.sauverReservation(r));
    notifyListeners();
  }

  /// Fait passer le lot à l'étape suivante ; retourne le nom de la nouvelle étape.
  String validerEtape(LotAtelier lot) {
    if (lot.etape < 5) {
      lot.etape++;
      activePipelineStep = lot.etape;
    } else {
      lots.remove(lot);
    }
    _persister((_) => _sauverLots());
    notifyListeners();
    return lot.etape <= 5 ? nomsEtapes[lot.etape - 1] : 'Terminé';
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
      icone: Icons.texture,
      couleur: const Color(0xFF8D6E63),
    ),
    MatierePremiere(
      id: 'MAT-CIRE',
      nom: 'Cire d’abeille d’épargne',
      unite: 'kg',
      seuil: 8,
      quantite: 3.5,
      fournisseur: 'Adjamé / Bassam',
      icone: Icons.water_drop,
      couleur: const Color(0xFFE0A100),
    ),
    MatierePremiere(
      id: 'MAT-INDIGO',
      nom: 'Pigments Indigo Naturel',
      unite: 'flacons',
      seuil: 4,
      quantite: 2,
      fournisseur: 'Adjamé / Bassam',
      icone: Icons.palette,
      couleur: const Color(0xFF283593),
    ),
  ];

  /// Remet chaque matière sous le seuil au double de son seuil.
  int reapprovisionnerTout() {
    var n = 0;
    for (final m in matieres) {
      if (m.ratio < 1) {
        m.quantite = m.seuil * 2;
        _persister((d) => d.sauverMatiere(m.id, m.quantite));
        n++;
      }
    }
    notifyListeners();
    return n;
  }

  void enregistrerReception(MatierePremiere m, double quantiteRecue) {
    m.quantite += quantiteRecue;
    _persister((d) => d.sauverMatiere(m.id, m.quantite));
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
