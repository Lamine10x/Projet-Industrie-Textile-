import 'package:flutter/material.dart';

import '../services/app_state.dart';
import 'visite_guidee.dart';

/// Repères posés sur les éléments de l'interface que les tutoriels mettent en lumière.
class Reperes {
  Reperes._();
  static final onglets = List.generate(5, (i) => GlobalKey(debugLabel: 'onglet$i'));
  static final avatar = GlobalKey(debugLabel: 'avatar');
  static final aide = GlobalKey(debugLabel: 'aide');

  // Tableau de bord
  static final resumeJour = GlobalKey(debugLabel: 'resumeJour');
  static final alertes = GlobalKey(debugLabel: 'alertes');
  static final live = GlobalKey(debugLabel: 'live');
  static final actionsRapides = GlobalKey(debugLabel: 'actionsRapides');
  static final accueil = GlobalKey(debugLabel: 'accueil');
  static final commandes = GlobalKey(debugLabel: 'commandes');

  // Stocks
  static final reappro = GlobalKey(debugLabel: 'reappro');
  static final premiereMatiere = GlobalKey(debugLabel: 'premiereMatiere');
  static final nouvelleMatiere = GlobalKey(debugLabel: 'nouvelleMatiere');
  static final syntheseCatalogue = GlobalKey(debugLabel: 'syntheseCatalogue');
  static final ajouterPiece = GlobalKey(debugLabel: 'ajouterPiece');
  static final premierePiece = GlobalKey(debugLabel: 'premierePiece');

  // Atelier
  static final sousOnglets = GlobalKey(debugLabel: 'sousOnglets');
  static final pipeline = GlobalKey(debugLabel: 'pipeline');
  static final lotsEtape = GlobalKey(debugLabel: 'lotsEtape');
  static final calendrier = GlobalKey(debugLabel: 'calendrier');
  static final nouvelAtelier = GlobalKey(debugLabel: 'nouvelAtelier');
  static final cuves = GlobalKey(debugLabel: 'cuves');

  // Ventes
  static final recetteCaisse = GlobalKey(debugLabel: 'recetteCaisse');
  static final regimeTarif = GlobalKey(debugLabel: 'regimeTarif');
  static final articles = GlobalKey(debugLabel: 'articles');

  // Vitrine
  static final vitrineEntete = GlobalKey(debugLabel: 'vitrineEntete');
  static final vitrineGalerie = GlobalKey(debugLabel: 'vitrineGalerie');
  static final vitrineSite = GlobalKey(debugLabel: 'vitrineSite');
}

/// Pose un repère sur un élément (sans rien changer à son affichage).
Widget repere(GlobalKey cle, Widget enfant) => KeyedSubtree(key: cle, child: enfant);

class Tutoriel {
  final String id;
  final String titre;
  final String resume;
  final IconData icone;
  final Color couleur;
  final List<EtapeVisite> Function() etapes;

  /// Onglets (0 à 4) où ce tutoriel est proposé par le bouton « Aide ».
  final Set<int> onglets;
  const Tutoriel({
    required this.id,
    required this.titre,
    required this.resume,
    required this.icone,
    required this.couleur,
    required this.etapes,
    this.onglets = const {},
  });
}

/// Tutoriels utiles sur l'onglet [onglet], les plus simples d'abord.
List<Tutoriel> tutorielsPourOnglet(int onglet) => tousLesTutoriels.where((t) => t.onglets.contains(onglet)).toList();

AppState get _s => AppState.instance;
void Function() _onglet(int i, {int? sous}) => () {
      if (sous != null) _s.setSousOngletAtelier(sous);
      _s.setActiveTab(i);
    };

/// Un tutoriel par fonctionnalité de l'appli.
final List<Tutoriel> tousLesTutoriels = [
  Tutoriel(
    id: 'decouverte',
    onglets: const {0, 1, 2, 3, 4},
    titre: 'Découvrir l’appli',
    resume: 'Les 5 onglets et le menu profil',
    icone: Icons.explore_outlined,
    couleur: const Color(0xFF031636),
    etapes: () => [
      const EtapeVisite(
        titre: 'Bienvenue dans J.COCO',
        texte: 'Cette appli gère tout l’atelier, même sans Internet : stocks, production, ateliers clients, ventes et vitrine. Suivez le guide !',
        icone: Icons.waving_hand_outlined,
      ),
      EtapeVisite(cible: Reperes.onglets[0], preparer: _onglet(0), icone: Icons.dashboard_outlined, titre: 'Accueil',
          texte: 'Le résumé de la journée : recette, alertes de rupture et production en cours.'),
      EtapeVisite(cible: Reperes.onglets[1], icone: Icons.texture, titre: 'Stocks',
          texte: 'Matières premières (tissu, cire, pigments) et catalogue des pièces finies avec leurs photos et prix.'),
      EtapeVisite(cible: Reperes.onglets[2], icone: Icons.water_drop_outlined, titre: 'Atelier',
          texte: 'Le suivi des lots de fabrication, et le calendrier des ateliers découverte avec les clients et touristes.'),
      EtapeVisite(cible: Reperes.onglets[3], icone: Icons.handshake_outlined, titre: 'Ventes',
          texte: 'La caisse : ajoutez des pièces au panier et encaissez en espèces, Wave ou Orange Money.'),
      EtapeVisite(cible: Reperes.onglets[4], icone: Icons.storefront_outlined, titre: 'Vitrine',
          texte: 'Les créations de l’atelier et les liens WhatsApp et site web à partager aux clients.'),
      EtapeVisite(cible: Reperes.aide, icone: Icons.help_outline, titre: 'Le bouton Aide',
          texte: 'Perdu sur un écran ? Touchez « ? » : l’appli vous propose les tutoriels qui expliquent cet écran.'),
      EtapeVisite(cible: Reperes.avatar, icone: Icons.person_outline, titre: 'Votre profil',
          texte: 'Touchez vos initiales pour : tous les tutoriels, les statistiques, la sauvegarde, le code PIN et l’empreinte.'),
    ],
  ),
  Tutoriel(
    id: 'journee',
    onglets: const {0},
    titre: 'Ma journée à l’atelier',
    resume: 'Les bons gestes du matin au soir',
    icone: Icons.wb_twilight,
    couleur: const Color(0xFFE5A93C),
    etapes: () => [
      const EtapeVisite(
        icone: Icons.wb_sunny_outlined,
        titre: 'Le matin',
        texte: 'En arrivant, ouvrez l’appli sur l’Accueil : en un coup d’œil vous voyez ce qui manque et ce qui est prévu aujourd’hui.',
      ),
      EtapeVisite(cible: Reperes.alertes, preparer: _onglet(0), icone: Icons.warning_amber_rounded, titre: '1. Regarder les alertes',
          texte: 'Une carte rouge = une matière ou une pièce presque épuisée. Commandez au fournisseur ou lancez un lot avant la rupture.'),
      EtapeVisite(cible: Reperes.pipeline, preparer: _onglet(2, sous: 0), icone: Icons.water_drop_outlined, titre: '2. Suivre la production',
          texte: 'Dans « Atelier », faites avancer les lots quand une étape est finie (cirage, cuve, séchage…).'),
      EtapeVisite(cible: Reperes.calendrier, preparer: _onglet(2, sous: 1), icone: Icons.event_available, titre: '3. Les ateliers clients',
          texte: 'Vérifiez les réservations du jour et préparez le matériel à l’avance.'),
      EtapeVisite(cible: Reperes.recetteCaisse, preparer: _onglet(3), icone: Icons.point_of_sale, titre: '4. Enregistrer chaque vente',
          texte: 'Chaque pièce vendue passe par la caisse : le stock et la recette se mettent à jour tout seuls.'),
      EtapeVisite(cible: Reperes.avatar, preparer: _onglet(0), icone: Icons.nights_stay_outlined, titre: '5. Le soir',
          texte: 'Regardez la recette du jour, puis une fois par semaine faites une sauvegarde (menu profil › Sauvegarde).'),
    ],
  ),
  Tutoriel(
    id: 'dashboard',
    onglets: const {0},
    titre: 'Tableau de bord',
    resume: 'Résumé du jour, alertes et production live',
    icone: Icons.dashboard_outlined,
    couleur: const Color(0xFF3355B5),
    etapes: () => [
      EtapeVisite(cible: Reperes.resumeJour, preparer: _onglet(0), icone: Icons.today, titre: 'Résumé du jour',
          texte: 'Recette encaissée, nombre de ventes, pièces vendues et ateliers clients du jour. Touchez la carte pour voir les statistiques.'),
      EtapeVisite(cible: Reperes.alertes, icone: Icons.warning_amber_rounded, titre: 'Alertes anti-rupture',
          texte: 'Calculées automatiquement : une matière ou une pièce passe sous son seuil et l’alerte apparaît. « Réceptionner » ajoute une livraison, « Lancer un lot » démarre une fabrication.'),
      EtapeVisite(cible: Reperes.live, icone: Icons.water_drop, titre: 'Atelier en cours',
          texte: 'Le nombre de lots au cirage, en cuve et au séchage, et les pièces prêtes à vendre.'),
      EtapeVisite(cible: Reperes.actionsRapides, icone: Icons.touch_app_outlined, titre: 'Actions rapides',
          texte: 'Un nouveau lot, une vente ou la vitrine en un seul geste.'),
    ],
  ),
  Tutoriel(
    id: 'catalogue',
    onglets: const {1, 3},
    titre: 'Catalogue & pièces',
    resume: 'Ajouter une pièce, sa photo, son prix',
    icone: Icons.checkroom_outlined,
    couleur: const Color(0xFFA23E18),
    etapes: () => [
      EtapeVisite(cible: Reperes.syntheseCatalogue, preparer: _onglet(1), icone: Icons.inventory_2_outlined, titre: 'Stock prêt à vendre',
          texte: 'Le nombre de pièces en rayon, leur valeur totale et combien sont à l’optimum, au seuil bas ou en rupture.'),
      EtapeVisite(cible: Reperes.ajouterPiece, icone: Icons.add_circle_outline, titre: 'Ajouter une pièce',
          texte: 'Prenez la pièce en photo (ou choisissez-la dans la galerie), donnez-lui un nom, une longueur, un prix, le stock et le seuil d’alerte.'),
      EtapeVisite(cible: Reperes.premierePiece, icone: Icons.edit_outlined, titre: 'Modifier une pièce',
          texte: 'Touchez une pièce pour changer son prix, son stock ou sa photo. Le bouton « Supprimer » est en bas du formulaire.'),
    ],
  ),
  Tutoriel(
    id: 'matieres',
    onglets: const {1},
    titre: 'Matières premières',
    resume: 'Suivre tissu, cire, pigments',
    icone: Icons.texture,
    couleur: const Color(0xFF8D6E63),
    etapes: () => [
      EtapeVisite(cible: Reperes.premiereMatiere, preparer: _onglet(1), icone: Icons.texture, titre: 'Une matière',
          texte: 'La jauge compare le stock au seuil de sécurité. « Enregistrer réception » ajoute une livraison du fournisseur. Touchez la carte pour la modifier.'),
      EtapeVisite(cible: Reperes.nouvelleMatiere, icone: Icons.add, titre: 'Nouvelle matière',
          texte: 'Ajoutez une matière : catégorie, fournisseur, unité (yards, kg, flacons…), quantité et seuil.'),
      EtapeVisite(cible: Reperes.reappro, icone: Icons.local_shipping_outlined, titre: 'Tout réapprovisionner',
          texte: 'Après une grosse livraison, remet d’un coup toutes les matières au-dessus de leur seuil.'),
    ],
  ),
  Tutoriel(
    id: 'reception',
    onglets: const {0, 1},
    titre: 'Recevoir une livraison',
    resume: 'Ajouter du tissu, de la cire ou des pigments',
    icone: Icons.local_shipping_outlined,
    couleur: const Color(0xFF6D4C41),
    etapes: () => [
      const EtapeVisite(
        icone: Icons.inventory_outlined,
        titre: 'Le fournisseur livre',
        texte: 'Dès que la marchandise arrive, enregistrez-la : le stock reste juste et les alertes disparaissent.',
      ),
      EtapeVisite(cible: Reperes.alertes, preparer: _onglet(0), icone: Icons.warning_amber_rounded, titre: 'Depuis une alerte',
          texte: 'Sur une alerte de matière, touchez « Réceptionner » et tapez la quantité reçue.'),
      EtapeVisite(cible: Reperes.premiereMatiere, preparer: _onglet(1), icone: Icons.add_box_outlined, titre: 'Ou depuis Stocks',
          texte: 'Sur la carte de la matière, touchez « Enregistrer réception », puis la quantité livrée (en yards, kg ou flacons).'),
      EtapeVisite(cible: Reperes.reappro, icone: Icons.local_shipping_outlined, titre: 'Grosse livraison',
          texte: '« Tout réapprovisionner » remet en une fois toutes les matières au-dessus de leur seuil.'),
    ],
  ),
  Tutoriel(
    id: 'production',
    onglets: const {2},
    titre: 'Production & lots',
    resume: 'Lancer un lot et le suivre étape par étape',
    icone: Icons.factory_outlined,
    couleur: const Color(0xFF1A2B4C),
    etapes: () => [
      EtapeVisite(cible: Reperes.sousOnglets, preparer: _onglet(2, sous: 0), icone: Icons.factory_outlined, titre: 'Production',
          texte: 'L’onglet Atelier a deux parties : la production des pièces et les ateliers clients.'),
      EtapeVisite(cible: Reperes.pipeline, icone: Icons.swap_calls, titre: 'Les 5 étapes',
          texte: 'Préparation, cirage, cuves, séchage, finition. Touchez une étape pour voir ses lots.'),
      EtapeVisite(cible: Reperes.lotsEtape, icone: Icons.check_circle_outline, titre: 'Faire avancer un lot',
          texte: 'Le bouton de chaque lot le passe à l’étape suivante. Après la finition, les pièces rejoignent la boutique.'),
      EtapeVisite(cible: Reperes.actionsRapides, preparer: _onglet(0), icone: Icons.playlist_add, titre: 'Lancer un lot',
          texte: '« + Nouveau lot » : choisissez le motif, l’artisan et le métrage. Le lot démarre à l’étape 1.'),
    ],
  ),
  Tutoriel(
    id: 'cuves',
    onglets: const {2},
    titre: 'Les cuves de teinture',
    resume: 'Niveau du bain, température, état',
    icone: Icons.waves,
    couleur: const Color(0xFF031636),
    etapes: () => [
      EtapeVisite(cible: Reperes.cuves, preparer: _onglet(2, sous: 0), icone: Icons.waves, titre: 'L’état des cuves',
          texte: 'En bas de « Production », chaque cuve montre son niveau de bain et sa température.'),
      const EtapeVisite(icone: Icons.palette_outlined, titre: 'Lire les couleurs',
          texte: 'Barre verte : la cuve est prête pour l’immersion. Barre orange : le bain est bas, il faut le recompléter avant de teindre.'),
    ],
  ),
  Tutoriel(
    id: 'ateliers',
    onglets: const {2},
    titre: 'Ateliers clients',
    resume: 'Réservations, rappels et factures',
    icone: Icons.event_note,
    couleur: const Color(0xFF059669),
    etapes: () => [
      EtapeVisite(cible: Reperes.calendrier, preparer: _onglet(2, sous: 1), icone: Icons.calendar_month, titre: 'Le calendrier',
          texte: 'Les jours avec des points ont des ateliers réservés. Touchez un jour pour voir ses réservations.'),
      EtapeVisite(cible: Reperes.nouvelAtelier, icone: Icons.add, titre: 'Nouvel atelier',
          texte: 'Enregistrez un client ou un groupe de touristes : date, heure, nombre de personnes, formule et source (WhatsApp, site…).'),
      const EtapeVisite(icone: Icons.receipt_long_outlined, titre: 'La fiche de réservation',
          texte: 'Touchez une réservation pour : préparer le matériel, programmer les rappels, envoyer un message WhatsApp au client et établir la facture (acompte, remise, encaissement).'),
    ],
  ),
  Tutoriel(
    id: 'commandes',
    onglets: const {0},
    titre: 'Commandes des partenaires',
    resume: 'Répondre aux stylistes et grossistes',
    icone: Icons.handshake_outlined,
    couleur: const Color(0xFF7B290F),
    etapes: () => [
      EtapeVisite(cible: Reperes.commandes, preparer: _onglet(0), icone: Icons.handshake_outlined, titre: 'Les demandes reçues',
          texte: 'Sur l’Accueil, cette partie liste les demandes des stylistes et partenaires : quantité, motif, délai.'),
      const EtapeVisite(icone: Icons.chat_outlined, titre: 'Répondre sur WhatsApp',
          texte: '« Répondre sur WhatsApp » ouvre la conversation avec le message déjà préparé. Il ne reste qu’à l’envoyer.'),
      EtapeVisite(cible: Reperes.actionsRapides, icone: Icons.playlist_add, titre: 'Lancer la fabrication',
          texte: 'Commande acceptée ? « + Nouveau lot » démarre la production des pièces demandées.'),
    ],
  ),
  Tutoriel(
    id: 'caisse',
    onglets: const {3},
    titre: 'Ventes & encaissement',
    resume: 'Panier, tarif gros, Wave et Orange Money',
    icone: Icons.point_of_sale,
    couleur: const Color(0xFFE0A100),
    etapes: () => [
      EtapeVisite(cible: Reperes.recetteCaisse, preparer: _onglet(3), icone: Icons.payments_outlined, titre: 'Recette du jour',
          texte: 'Le total encaissé aujourd’hui, séparé entre grossistes et détail.'),
      EtapeVisite(cible: Reperes.regimeTarif, icone: Icons.sell_outlined, titre: 'Détail ou gros',
          texte: 'Choisissez le tarif avant d’ajouter les pièces : le tarif gros applique la remise grossiste.'),
      EtapeVisite(cible: Reperes.articles, icone: Icons.add_shopping_cart, titre: 'Ajouter au panier',
          texte: 'Le bouton « + » de chaque pièce l’ajoute au panier. Touchez la photo pour l’agrandir et la montrer au client.'),
      const EtapeVisite(icone: Icons.qr_code_2, titre: 'Encaisser',
          texte: 'Le panier apparaît en bas : « Encaisser », puis espèces, Wave ou Orange Money. Le stock baisse tout seul et le ticket peut être envoyé au client sur WhatsApp.'),
    ],
  ),
  Tutoriel(
    id: 'vitrine',
    onglets: const {4},
    titre: 'Vitrine',
    resume: 'Montrer les créations aux clients',
    icone: Icons.storefront_outlined,
    couleur: const Color(0xFFC8622A),
    etapes: () => [
      EtapeVisite(cible: Reperes.vitrineEntete, preparer: _onglet(4), icone: Icons.chat_outlined, titre: 'Contact de l’atelier',
          texte: 'Le bouton WhatsApp ouvre une conversation avec l’atelier ; le compte Instagram est indiqué à côté.'),
      EtapeVisite(cible: Reperes.vitrineGalerie, icone: Icons.photo_library_outlined, titre: 'Nos créations',
          texte: 'La galerie à montrer aux clients en boutique.'),
      EtapeVisite(cible: Reperes.vitrineSite, icone: Icons.public, titre: 'Site web',
          texte: 'Le site vitrine présente les créations et reçoit les demandes d’ateliers et de partenariats.'),
    ],
  ),
  Tutoriel(
    id: 'statistiques',
    onglets: const {0, 3},
    titre: 'Historique & statistiques',
    resume: 'Recette, gros / détail, meilleures ventes',
    icone: Icons.bar_chart_rounded,
    couleur: const Color(0xFF3355B5),
    etapes: () => [
      EtapeVisite(cible: Reperes.resumeJour, preparer: _onglet(0), icone: Icons.bar_chart_rounded, titre: 'Ouvrir les statistiques',
          texte: 'Touchez « Stats » sur la carte du jour, ou passez par le menu profil.'),
      const EtapeVisite(icone: Icons.date_range, titre: 'Choisir la période',
          texte: '7 jours, 30 jours, la haute saison (janvier à juin) ou tout l’historique.'),
      const EtapeVisite(icone: Icons.insights, titre: 'Lire les chiffres',
          texte: 'Recette, panier moyen, part gros / détail, modes de paiement et pièces les plus vendues. Touchez une barre du graphique pour voir sa valeur, ou « Tableau » pour les chiffres exacts.'),
    ],
  ),
  Tutoriel(
    id: 'sauvegarde',
    onglets: const {0},
    titre: 'Sauvegarde & restauration',
    resume: 'Ne jamais perdre les données',
    icone: Icons.cloud_upload_outlined,
    couleur: const Color(0xFF546E7A),
    etapes: () => [
      EtapeVisite(cible: Reperes.avatar, preparer: _onglet(0), icone: Icons.person_outline, titre: 'Dans le menu profil',
          texte: 'Touchez vos initiales, puis « Sauvegarde & restauration ».'),
      const EtapeVisite(icone: Icons.ios_share, titre: 'Sauvegarder',
          texte: '« Sauvegarder et partager » crée un fichier avec tout l’atelier (photos comprises). Envoyez-le sur WhatsApp ou Google Drive. Faites-le au moins une fois par semaine.'),
      const EtapeVisite(icone: Icons.settings_backup_restore, titre: 'Restaurer',
          texte: 'Sur un nouveau téléphone : « Restaurer depuis un fichier » et choisissez la sauvegarde. Le code PIN n’est jamais dans le fichier.'),
    ],
  ),
  Tutoriel(
    id: 'securite',
    onglets: const {0},
    titre: 'Sécurité & connexion',
    resume: 'Code PIN, empreinte, mot de passe oublié',
    icone: Icons.lock_outline,
    couleur: const Color(0xFFBA1A1A),
    etapes: () => [
      EtapeVisite(cible: Reperes.avatar, preparer: _onglet(0), icone: Icons.person_outline, titre: 'Le menu profil',
          texte: 'Les réglages de sécurité sont dans le menu profil.'),
      const EtapeVisite(icone: Icons.fingerprint, titre: 'Empreinte',
          texte: 'Activez « Connexion par empreinte » pour ouvrir l’atelier d’un simple geste.'),
      const EtapeVisite(icone: Icons.pin_outlined, titre: 'Code PIN',
          texte: '« Changer le code PIN » le remplace. Après 5 erreurs, l’accès est bloqué quelques instants.'),
      const EtapeVisite(icone: Icons.help_outline, titre: 'Code oublié ?',
          texte: 'Sur l’écran de connexion, « PIN / mot de passe oublié ? » : répondez à votre question secrète pour choisir un nouveau code.'),
    ],
  ),
  Tutoriel(
    id: 'depannage',
    onglets: const {0, 1, 2, 3, 4},
    titre: 'En cas de problème',
    resume: 'Les solutions aux soucis courants',
    icone: Icons.support_outlined,
    couleur: const Color(0xFF00796B),
    etapes: () => [
      const EtapeVisite(icone: Icons.chat_bubble_outline, titre: 'WhatsApp ne s’ouvre pas',
          texte: 'Vérifiez que WhatsApp est installé et que le numéro est complet, par exemple 07 88 44 22 10.'),
      const EtapeVisite(icone: Icons.remove_shopping_cart_outlined, titre: 'Une pièce n’apparaît pas en caisse',
          texte: 'Son stock est à 0. Allez dans Stocks, touchez la pièce et corrigez la quantité en stock.'),
      const EtapeVisite(icone: Icons.pin_outlined, titre: 'Code PIN oublié',
          texte: 'Sur l’écran de connexion, « PIN / mot de passe oublié ? » puis répondez à votre question secrète.'),
      const EtapeVisite(icone: Icons.phonelink_setup, titre: 'Nouveau téléphone',
          texte: 'Installez l’appli, puis menu profil › Sauvegarde › « Restaurer depuis un fichier » avec votre dernière sauvegarde.'),
      EtapeVisite(cible: Reperes.aide, preparer: _onglet(0), icone: Icons.help_outline, titre: 'Toujours bloqué ?',
          texte: 'Touchez « ? » sur n’importe quel écran pour revoir le tutoriel qui l’explique.'),
    ],
  ),
];
