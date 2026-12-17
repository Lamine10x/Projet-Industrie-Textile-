import 'package:intl/intl.dart';

import '../data/depot_atelier.dart';
import '../services/site_service.dart';
import 'reservation_atelier.dart';

const Map<String, String> libellesModesPaiement = {'especes': 'Espèces', 'wave': 'Wave', 'orange': 'Orange Money', 'moov': 'Moov Money'};

String montantFcfa(int v) => '${NumberFormat.decimalPattern('fr_FR').format(v)} FCFA';

enum StatutRecu {
  paye('PAYÉ'),
  aVerifier('PAIEMENT À VÉRIFIER'),
  resteAPayer('RESTE À PAYER');

  final String libelle;
  const StatutRecu(this.libelle);
}

class LigneRecu {
  final String libelle;
  final int quantite;
  final int prixUnitaire;
  const LigneRecu(this.libelle, this.quantite, this.prixUnitaire);
  int get total => quantite * prixUnitaire;
}

/// Reçu d'une vente ou d'un atelier : les mêmes informations servent à l'écran,
/// au PDF et au message WhatsApp.
class Recu {
  static const telephoneAtelier = '+225 01 60 84 53 04';

  final String titre;
  final String numero;

  /// Date du paiement (null : atelier pas encore encaissé).
  final DateTime? date;
  final String client;
  final String telephone;

  /// Précision sous l'en-tête (formule et date de l'atelier, tarif gros).
  final String objet;
  final List<LigneRecu> lignes;
  final String libelleRemise;
  final int total;
  final int acompte;
  final int resteAPayer;
  final String mode;
  final String reference;
  final int? especesRecues;
  final StatutRecu statut;

  const Recu({
    required this.titre,
    required this.numero,
    required this.date,
    required this.lignes,
    required this.total,
    required this.mode,
    required this.statut,
    this.client = '',
    this.telephone = '',
    this.objet = '',
    this.libelleRemise = 'Remise',
    this.acompte = 0,
    this.resteAPayer = 0,
    this.reference = '',
    this.especesRecues,
  });

  factory Recu.vente(Vente v) {
    final sousTotal = v.lignes.fold(0, (s, l) => s + l.total);
    return Recu(
      titre: 'Reçu de vente',
      numero: v.numeroRecu,
      date: v.date,
      client: v.nomClient,
      telephone: v.telephoneClient,
      objet: v.regime == 'gros' ? 'Vente en gros' : '',
      lignes: [for (final l in v.lignes) LigneRecu(l.libelle, l.quantite, l.prixUnitaire)],
      libelleRemise: sousTotal > v.total ? 'Remise gros (-${((sousTotal - v.total) * 100 / sousTotal).round()} %)' : 'Remise',
      total: v.total,
      mode: libellesModesPaiement[v.mode] ?? v.mode,
      reference: v.reference,
      especesRecues: v.especesRecues,
      statut: v.aVerifier ? StatutRecu.aVerifier : StatutRecu.paye,
    );
  }

  factory Recu.atelier(ReservationAtelier r) => Recu(
        titre: r.estSolde ? 'Reçu d’atelier' : 'Facture d’atelier',
        numero: r.numeroFacture,
        date: r.datePaiement,
        client: r.client,
        telephone: r.telephone,
        objet: '${r.formule.nom}, le ${DateFormat('d MMMM yyyy à HH:mm', 'fr_FR').format(r.debut)}',
        lignes: [
          for (final l in r.lignesAtelier) LigneRecu('Atelier ${l.libelle}', l.quantite, l.prix),
          for (final s in r.supplements) LigneRecu(s.libelle, 1, s.montant),
        ],
        libelleRemise: 'Remise (-${r.remisePourcent} %)',
        total: r.total,
        acompte: r.acompte,
        resteAPayer: r.resteAPayer,
        mode: r.modePaiement ?? '',
        reference: r.referencePaiement,
        statut: !r.estSolde
            ? StatutRecu.resteAPayer
            : r.paiementAVerifier
                ? StatutRecu.aVerifier
                : StatutRecu.paye,
      );

  int get sousTotal => lignes.fold(0, (s, l) => s + l.total);
  int get remise => sousTotal - total;
  int get monnaie => especesRecues == null ? 0 : especesRecues! - total;
  String get dateTexte => date == null ? '' : DateFormat('dd/MM/yyyy à HH:mm').format(date!);

  /// Lignes du bas du reçu, dans l'ordre : (libellé, valeur).
  List<(String, String)> get details => [
        if (acompte > 0) ('Acompte versé', montantFcfa(acompte)),
        if (statut == StatutRecu.resteAPayer) ('Reste à payer', montantFcfa(resteAPayer)),
        if (mode.isNotEmpty) ('Mode de paiement', mode),
        if (reference.isNotEmpty) ('Réf. transaction', reference),
        if (especesRecues != null) ...[
          ('Espèces reçues', montantFcfa(especesRecues!)),
          ('Monnaie rendue', montantFcfa(monnaie)),
        ],
      ];

  String get message {
    final b = StringBuffer()
      ..writeln('*J.COCO ATELIER BATIK*')
      ..writeln('$titre N° $numero');
    if (date != null) b.writeln('${statut == StatutRecu.aVerifier ? 'Date :' : 'Payé le'} $dateTexte');
    if (client.isNotEmpty) b.writeln('Client : $client');
    if (objet.isNotEmpty) b.writeln(objet);
    b.writeln();
    for (final l in lignes) {
      b.writeln('• ${l.libelle} : ${l.quantite} × ${montantFcfa(l.prixUnitaire)} = ${montantFcfa(l.total)}');
    }
    b.writeln();
    if (remise > 0) {
      b
        ..writeln('Sous-total : ${montantFcfa(sousTotal)}')
        ..writeln('$libelleRemise : - ${montantFcfa(remise)}');
    }
    b.writeln('*TOTAL : ${montantFcfa(total)}*');
    for (final (l, v) in details) {
      b.writeln('$l : $v');
    }
    b
      ..writeln('Statut : ${statut.libelle}')
      ..writeln()
      ..writeln('Merci pour votre confiance !')
      ..write(SiteService.adresse);
    return b.toString();
  }
}
