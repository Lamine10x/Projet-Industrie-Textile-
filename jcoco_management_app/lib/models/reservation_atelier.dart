import 'package:flutter/material.dart';

/// Tarif unique des ateliers, le même pour toutes les formules (identique au site web).
class TarifAtelier {
  TarifAtelier._();

  static const int adulte = 10000; // FCFA
  static const int enfant = 5000; // FCFA
  static const Duration duree = Duration(hours: 2, minutes: 30);

  /// Durée lisible : « 2 h 30 ».
  static String get dureeTexte => '${duree.inHours} h ${(duree.inMinutes % 60).toString().padLeft(2, '0')}';

  static int total({required int adultes, required int enfants}) => adultes * adulte + enfants * enfant;
}

/// Formule d'atelier découverte proposée aux clients et touristes.
class FormuleAtelier {
  final String id;
  final String nom;
  final String description;
  final Color couleur;
  final IconData icone;

  /// Matériel nécessaire, par participant (nom -> quantité, unité).
  final List<MaterielParPersonne> materiel;

  /// Matériel commun, quel que soit le nombre de participants.
  final List<String> materielCommun;

  const FormuleAtelier({
    required this.id,
    required this.nom,
    required this.description,
    required this.couleur,
    required this.icone,
    required this.materiel,
    required this.materielCommun,
  });
}

class MaterielParPersonne {
  final String nom;
  final double quantite;
  final String unite;
  const MaterielParPersonne(this.nom, this.quantite, this.unite);
}

/// Catalogue des formules d'atelier (prix et durée : voir [TarifAtelier]).
class CatalogueFormules {
  CatalogueFormules._();

  static const tampons = FormuleAtelier(
    id: 'tampons',
    nom: 'Initiation aux tampons Adinkra',
    description: 'Impression à la cire chaude avec les tampons en bois de l’atelier.',
    couleur: Color(0xFFA23E18),
    icone: Icons.approval,
    materiel: [
      MaterielParPersonne('Coupon de coton blanc', 1, 'pièce (2 yards)'),
      MaterielParPersonne('Cire d’abeille', 0.25, 'kg'),
      MaterielParPersonne('Tablier', 1, 'pièce'),
    ],
    materielCommun: ['Tampons en bois (jeu complet)', 'Réchaud + marmite à cire', 'Bain de teinture préparé', 'Fer à repasser + papier journal'],
  );

  static const peinture = FormuleAtelier(
    id: 'peinture',
    nom: 'Peinture batik au pinceau',
    description: 'Dessin libre à la cire au pinceau puis teinture en cuve.',
    couleur: Color(0xFF283593),
    icone: Icons.brush,
    materiel: [
      MaterielParPersonne('Coupon de coton blanc', 1, 'pièce (2 yards)'),
      MaterielParPersonne('Cire d’abeille', 0.3, 'kg'),
      MaterielParPersonne('Pinceau + tjanting', 1, 'jeu'),
      MaterielParPersonne('Tablier', 1, 'pièce'),
    ],
    materielCommun: ['Cuve indigo prête', 'Réchaud + marmite à cire', 'Cadres de tension', 'Étendoir de séchage'],
  );

  static const tieDye = FormuleAtelier(
    id: 'tiedye',
    nom: 'Tie-dye & teinture végétale',
    description: 'Nouages et teinture en couleurs vives, idéal en famille.',
    couleur: Color(0xFFE0A100),
    icone: Icons.water_drop,
    materiel: [
      MaterielParPersonne('Coupon de coton blanc', 1, 'pièce (2 yards)'),
      MaterielParPersonne('Élastiques et ficelles', 1, 'lot'),
      MaterielParPersonne('Gants', 1, 'paire'),
    ],
    materielCommun: ['Pigments (jaune, turquoise, orange)', 'Bassines de rinçage', 'Fixateur de couleur'],
  );

  static const toutes = [tampons, peinture, tieDye];

  static FormuleAtelier parId(String id) => toutes.firstWhere((f) => f.id == id, orElse: () => tampons);
}

enum StatutReservation { demandee, confirmee, terminee, annulee }

extension StatutReservationTexte on StatutReservation {
  String get libelle => switch (this) {
        StatutReservation.demandee => 'Demande',
        StatutReservation.confirmee => 'Confirmé',
        StatutReservation.terminee => 'Terminé',
        StatutReservation.annulee => 'Annulé',
      };

  Color get couleur => switch (this) {
        StatutReservation.demandee => const Color(0xFFE0A100),
        StatutReservation.confirmee => const Color(0xFF059669),
        StatutReservation.terminee => const Color(0xFF283593),
        StatutReservation.annulee => const Color(0xFFBA1A1A),
      };
}

/// Rappels possibles avant un atelier.
enum Rappel { veilleAuSoir, deuxHeuresAvant, matinMeme }

extension RappelTexte on Rappel {
  String get libelle => switch (this) {
        Rappel.veilleAuSoir => 'La veille à 18 h',
        Rappel.matinMeme => 'Le jour même à 7 h',
        Rappel.deuxHeuresAvant => '2 heures avant',
      };

  DateTime moment(DateTime debut) => switch (this) {
        Rappel.veilleAuSoir => DateTime(debut.year, debut.month, debut.day - 1, 18),
        Rappel.matinMeme => DateTime(debut.year, debut.month, debut.day, 7),
        Rappel.deuxHeuresAvant => debut.subtract(const Duration(hours: 2)),
      };
}

/// Ligne libre ajoutée à la facture (transport, pagne supplémentaire…).
class LigneFacture {
  final String libelle;
  final int montant;
  const LigneFacture(this.libelle, this.montant);
}

/// Réservation d'un atelier découverte par un client ou un groupe de touristes.
class ReservationAtelier {
  final String id;
  String client;
  String telephone;
  DateTime debut;
  int adultes;
  int enfants;
  FormuleAtelier formule;
  String lieu;
  String notes;
  String source; // WhatsApp, Site vitrine, Instagram, Sur place…
  StatutReservation statut;
  Set<Rappel> rappels;

  /// Matériel préparé (coché) — clé = nom de l'élément.
  final Set<String> materielPrepare;

  // Facture
  /// Prix unique par personne, adulte ou enfant (ateliers facturés avant le tarif actuel).
  int? prixParPersonneNegocie;
  final List<LigneFacture> supplements;
  int remisePourcent;
  int acompte;
  int montantEncaisse;
  String? modePaiement;

  /// Référence mobile money du SMS de confirmation (plusieurs séparées par « / »).
  String referencePaiement;
  DateTime? datePaiement;

  ReservationAtelier({
    required this.id,
    required this.client,
    required this.telephone,
    required this.debut,
    required this.adultes,
    this.enfants = 0,
    required this.formule,
    this.lieu = 'Atelier J.COCO · Grand-Bassam',
    this.notes = '',
    this.source = 'WhatsApp',
    this.statut = StatutReservation.demandee,
    Set<Rappel>? rappels,
    Set<String>? materielPrepare,
    this.prixParPersonneNegocie,
    List<LigneFacture>? supplements,
    this.remisePourcent = 0,
    this.acompte = 0,
    this.montantEncaisse = 0,
    this.modePaiement,
    this.referencePaiement = '',
    this.datePaiement,
  })  : rappels = rappels ?? {Rappel.veilleAuSoir, Rappel.deuxHeuresAvant},
        materielPrepare = materielPrepare ?? {},
        supplements = supplements ?? [];

  DateTime get fin => debut.add(TarifAtelier.duree);

  int get participants => adultes + enfants;
  String get participantsTexte => decrireParticipants(adultes, enfants);

  /// « 2 adultes et 1 enfant », « 3 enfants »…
  static String decrireParticipants(int adultes, int enfants) => [
        if (adultes > 0 || enfants == 0) '$adultes adulte${adultes > 1 ? 's' : ''}',
        if (enfants > 0) '$enfants enfant${enfants > 1 ? 's' : ''}',
      ].join(' et ');

  /// Matériel à préparer, calculé selon la formule et le nombre de participants.
  List<String> get listeMateriel => [
        for (final m in formule.materiel) '${_qte(m.quantite * participants)} ${_accorder(m.unite, m.quantite * participants)} · ${m.nom}',
        ...formule.materielCommun,
      ];

  /// Accorde l'unité au pluriel (« 4 pièces », « 2 paires ») ; « kg » reste invariable.
  static String _accorder(String unite, double q) {
    if (q < 2) return unite;
    final mots = unite.split(' ');
    const invariables = {'kg', 'lot'};
    if (invariables.contains(mots.first) || mots.first.endsWith('s')) return unite;
    mots[0] = '${mots.first}s';
    return mots.join(' ');
  }

  static String _qte(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2).replaceAll('.', ',');

  double get avancementPreparation => listeMateriel.isEmpty ? 1 : materielPrepare.where(listeMateriel.contains).length / listeMateriel.length;

  // ---- Facture
  /// Détail de l'atelier sur la facture : une ligne par tarif.
  List<({String libelle, int quantite, int prix})> get lignesAtelier {
    final negocie = prixParPersonneNegocie;
    if (negocie != null) return [(libelle: participants > 1 ? 'personnes' : 'personne', quantite: participants, prix: negocie)];
    return [
      if (adultes > 0) (libelle: adultes > 1 ? 'adultes' : 'adulte', quantite: adultes, prix: TarifAtelier.adulte),
      if (enfants > 0) (libelle: enfants > 1 ? 'enfants' : 'enfant', quantite: enfants, prix: TarifAtelier.enfant),
    ];
  }

  int get sousTotalAtelier => lignesAtelier.fold(0, (s, l) => s + l.quantite * l.prix);
  int get totalSupplements => supplements.fold(0, (s, l) => s + l.montant);
  int get montantRemise => ((sousTotalAtelier + totalSupplements) * remisePourcent / 100).round();
  int get total => sousTotalAtelier + totalSupplements - montantRemise;
  int get dejaPaye => acompte + montantEncaisse;
  int get resteAPayer => (total - dejaPaye).clamp(0, 1 << 31);
  bool get paiementAVerifier => datePaiement != null && modePaiement != 'Espèces' && referencePaiement.isEmpty;
  bool get estSolde => total > 0 && resteAPayer == 0;

  String get numeroFacture => 'FA-${debut.year}${debut.month.toString().padLeft(2, '0')}-${id.substring(id.length - 4)}';

  /// Identifiants de notification (stables) pour chaque rappel.
  int idNotification(Rappel r) => (id.hashCode & 0x0FFFFFFF) * 4 + r.index;
}
