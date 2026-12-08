import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import '../core/constants/app_colors.dart';
import '../services/app_state.dart';
import '../services/whatsapp_service.dart';
import '../core/utils/initiales.dart';
import 'auth_screen.dart';
import 'paiement_mobile_sheet.dart';
import '../widgets/jcoco_visuels.dart';
import '../services/rappels_service.dart';
import 'ateliers_clients.dart';
import 'catalogue_formulaires.dart';
import 'statistiques_screen.dart';
import 'sauvegarde_sheet.dart';
import '../tutoriels/tutoriels.dart';
import '../tutoriels/tutoriels_screen.dart';
import '../tutoriels/visite_guidee.dart';
import 'package:intl/intl.dart';
import '../models/reservation_atelier.dart';
import '../data/depot_atelier.dart';
import '../services/compte_service.dart';
import '../services/biometrie_service.dart';

class MainShell extends StatefulWidget {
  /// Nom complet du gérant connecté (sert aux initiales de la bannière profil).
  final String nomGerant;
  final String telephoneGerant;

  const MainShell({super.key, this.nomGerant = '', this.telephoneGerant = ''});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final AppState _state = AppState.instance;

  void _surChangement() {
    if (mounted) setState(() {});
  }

  String get _nomGerant => widget.nomGerant.trim().isEmpty ? 'Gérant' : widget.nomGerant.trim();
  String get _initiales => initialesDe(widget.nomGerant);

  @override
  void initState() {
    super.initState();
    _state.addListener(_surChangement);
    // Programme les rappels des ateliers clients déjà enregistrés.
    for (final r in _state.reservations) {
      RappelsService.programmer(r);
    }
    // Laisse passer l'animation d'ouverture avant de proposer la visite.
    Future<void>.delayed(const Duration(milliseconds: 1800), _proposerPremiereVisite);
  }

  // Numéro WhatsApp de la partenaire Styliste Awa K. (donnée de démonstration)
  static const String _numeroAwaK = '+225 07 00 00 00 01';

  // Numéro réel de l'atelier (Achats & Réservations, page Instagram)
  static const String _numeroAtelier = '+225 01 60 84 53 04';

  /// Ouvre WhatsApp vers [numero] et prévient l'utilisateur en cas d'échec.
  Future<void> _ouvrirWhatsApp(String numero, {String message = ''}) async {
    if (!WhatsAppService.estValide(numero)) {
      afficherNotification(context, 'Numéro WhatsApp invalide. Exemple : 07 88 44 22 10', erreur: true);
      return;
    }
    final ok = await WhatsAppService.ouvrirConversation(numero, message: message);
    if (!ok && mounted) {
      afficherNotification(context, "Impossible d'ouvrir WhatsApp sur ce téléphone.", erreur: true);
    }
  }

  /// Demande le numéro WhatsApp du client (retourne null si annulé).
  Future<String?> _demanderNumeroClient() {
    final ctrl = TextEditingController();
    String? erreur;
    return showDialog<String>(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (dCtx2, setDialogState) => AlertDialog(
          title: const Text(
            'Numéro WhatsApp du client',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary),
          ),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(hintText: '07 88 44 22 10', prefixIcon: const Icon(Icons.phone_android), errorText: erreur),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Annuler')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary, foregroundColor: Colors.white),
              onPressed: () {
                if (!WhatsAppService.estValide(ctrl.text)) {
                  setDialogState(() => erreur = 'Numéro invalide');
                  return;
                }
                Navigator.pop(dCtx, ctrl.text.trim());
              },
              child: const Text('Envoyer'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _state.removeListener(_surChangement);
    super.dispose();
  }

  final CompteService _compte = CompteService();

  /// Changement du code PIN depuis le profil (l'ancien PIN est demandé).
  Future<void> _changerPin() async {
    final ancien = TextEditingController();
    final nouveau = TextEditingController();
    final confirmation = TextEditingController();
    String? erreur;
    InputDecoration deco(String l) => InputDecoration(labelText: l, counterText: '');
    TextField champ(TextEditingController c, String l, {bool focus = false}) => TextField(
      controller: c,
      autofocus: focus,
      obscureText: true,
      obscuringCharacter: '●',
      maxLength: 4,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 8),
      decoration: deco(l),
    );
    await showDialog(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, setD) => AlertDialog(
          title: const Text(
            'Changer le code PIN',
            style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.primary),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              champ(ancien, 'PIN actuel', focus: true),
              const SizedBox(height: 10),
              champ(nouveau, 'Nouveau PIN'),
              const SizedBox(height: 10),
              champ(confirmation, 'Confirmation'),
              if (erreur != null) ...[
                const SizedBox(height: 8),
                Text(
                  erreur!,
                  style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: const Text('Annuler')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary, foregroundColor: Colors.white),
              onPressed: () async {
                if (!RegExp(r'^\d{4}$').hasMatch(nouveau.text) || nouveau.text != confirmation.text) {
                  setD(() => erreur = 'Les deux nouveaux codes (4 chiffres) doivent être identiques.');
                  return;
                }
                final r = await _compte.verifierPin(ancien.text);
                if (!r.succes) {
                  setD(() => erreur = r.estBloque ? 'Trop d’essais. Réessayez dans ${r.bloqueEncore!.inSeconds} s.' : 'PIN actuel incorrect · ${r.essaisRestants} essai(s) restant(s).');
                  return;
                }
                await _compte.reinitialiser(nouveauPin: nouveau.text);
                if (d.mounted) Navigator.pop(d);
                if (mounted) afficherNotification(context, 'Nouveau code PIN enregistré');
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  /// Nombre de yards vendus (d'après la longueur des pièces : « 4 yards »…).
  int _yardsVendus(Iterable<Vente> ventes) {
    var total = 0;
    for (final v in ventes) {
      for (final l in v.lignes) {
        final piece = _state.pieces.where((p) => p.id == l.pieceId);
        final yards = piece.isEmpty ? 0 : int.tryParse(piece.first.longueur.split(' ').first) ?? 0;
        total += yards * l.quantite;
      }
    }
    return total;
  }

  Future<void> _ouvrirTutoriels() async {
    final t = await Navigator.of(context).push<Tutoriel>(MaterialPageRoute(builder: (_) => const TutorielsScreen()));
    if (t == null || !mounted) return;
    await _lancerTutoriel(t);
  }

  /// Lance directement la visite d'un tutoriel et la marque comme suivie.
  Future<void> _lancerTutoriel(Tutoriel t) async {
    final termine = await lancerVisite(context, t.etapes());
    if (termine) {
      _state.marquerTutoVu(t.id);
      if (mounted) afficherNotification(context, 'Tutoriel « ${t.titre} » terminé');
    }
  }

  /// Prénom du gérant, sans titre (« Maître Jean Kouadio » → « Jean »).
  String get _prenom {
    const titres = {'maître', 'maitre', 'mr', 'm.', 'monsieur', 'mme', 'madame', 'mlle'};
    final mots = _nomGerant.split(RegExp(r'\s+')).where((m) => !titres.contains(m.toLowerCase())).toList();
    return mots.isEmpty ? _nomGerant : mots.first;
  }

  String _voeuDuMoment() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Belle journée à l’atelier !';
    if (h < 18) return 'Bon après-midi à l’atelier !';
    return 'Bonne fin de journée !';
  }

  String _salutation() {
    final h = DateTime.now().hour;
    final mot = h < 12 ? 'Bonjour' : (h < 18 ? 'Bon après-midi' : 'Bonsoir');
    return '$mot, $_prenom';
  }

  static const _conseils = [
    'Regardez les alertes chaque matin : une carte rouge veut dire qu’il faut commander ou fabriquer.',
    'Chaque vente passe par la caisse : le stock baisse tout seul et la recette est juste.',
    'Faites une sauvegarde une fois par semaine (menu profil › Sauvegarde).',
    'Perdu sur un écran ? Touchez « Aide » en haut : le bon tutoriel s’affiche.',
    'Pour une livraison du fournisseur, touchez « Enregistrer réception » sur la matière.',
    'Touchez la photo d’une pièce en caisse pour l’agrandir et la montrer au client.',
    'Un atelier client réservé ? Programmez les rappels pour ne pas l’oublier.',
  ];

  Widget _carteAccueil() {
    final maintenant = DateTime.now();
    final date = DateFormat('EEEE d MMMM', 'fr_FR').format(maintenant);
    final conseil = _conseils[maintenant.difference(DateTime(2026)).inDays.abs() % _conseils.length];
    final vus = _state.tutosVus.length;
    final total = tousLesTutoriels.length;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF0E6DE)),
        boxShadow: const [BoxShadow(color: Color(0x0F1A2B4C), blurRadius: 14, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [Color(0xFFFFDBCF), Color(0xFFFFB59C)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.waving_hand_rounded, color: AppColors.secondary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${date[0].toUpperCase()}${date.substring(1)}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.secondary),
                    ),
                    Text(
                      _voeuDuMoment(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.primary, letterSpacing: -0.3),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF6E5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFF6DFAE)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lightbulb_rounded, color: Color(0xFFD08A00), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Conseil du jour',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF8A5A00)),
                      ),
                      const SizedBox(height: 2),
                      Text(conseil, style: const TextStyle(fontSize: 13, height: 1.35, color: Color(0xFF4A3B22))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          PressionAnimee(
            onTap: _ouvrirTutoriels,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  const Icon(Icons.school_rounded, color: AppColors.primary, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Apprendre à utiliser l’appli',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: total == 0 ? 0 : vus / total,
                            minHeight: 5,
                            backgroundColor: const Color(0xFFE6E3DD),
                            valueColor: const AlwaysStoppedAnimation(AppColors.secondary),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text('$vus sur $total tutoriels suivis', style: const TextStyle(fontSize: 11.5, color: AppColors.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Bouton « Aide » : propose les tutoriels qui expliquent l'écran affiché.
  Future<void> _ouvrirAide() async {
    final onglet = _state.activeTab;
    final liste = tutorielsPourOnglet(onglet);
    final choisi = await showModalBottomSheet<Object>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: const Color(0xFFD9CFC7), borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: AppColors.secondaryFixed, borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.help_outline_rounded, color: AppColors.secondary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Aide · ${_getTabTitle(onglet)}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                        ),
                        const Text('Choisissez un tutoriel : l’appli vous montre où toucher.', style: TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              for (final t in liste)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PressionAnimee(
                    onTap: () => Navigator.pop(ctx, t),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE6E3DD)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(color: t.couleur.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(13)),
                            child: Icon(t.icone, color: t.couleur, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.titre,
                                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                                ),
                                Text(t.resume, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                              ],
                            ),
                          ),
                          Icon(
                            _state.tutosVus.contains(t.id) ? Icons.replay_circle_filled_rounded : Icons.play_circle_fill_rounded,
                            color: _state.tutosVus.contains(t.id) ? AppColors.emeraldSuccess : AppColors.secondary,
                            size: 32,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 4),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size.fromHeight(50),
                  side: const BorderSide(color: AppColors.primary, width: 1.4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => Navigator.pop(ctx, 'tous'),
                icon: const Icon(Icons.school_outlined),
                label: Text('Voir les ${tousLesTutoriels.length} tutoriels', style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choisi == null) return;
    if (choisi is Tutoriel) {
      await _lancerTutoriel(choisi);
    } else {
      await _ouvrirTutoriels();
    }
  }

  /// Au tout premier lancement, propose la visite « Découvrir l'appli ».
  Future<void> _proposerPremiereVisite() async {
    if (_state.tutosVus.isNotEmpty || !mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Icon(Icons.waving_hand_rounded, color: AppColors.secondary, size: 36),
        title: Text(
          'Bienvenue, $_prenom !',
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.primary),
        ),
        content: const Text(
          'Voulez-vous une visite guidée de l’appli ? Elle dure 1 minute et vous montre où toucher.\n\nVous pourrez la revoir avec le bouton « Aide ».',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, height: 1.4),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Plus tard')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.secondary),
            onPressed: () => Navigator.pop(d, true),
            child: const Text('C’est parti', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await _lancerTutoriel(tousLesTutoriels.firstWhere((t) => t.id == 'decouverte'));
    }
  }

  void _ouvrirStatistiques() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StatistiquesScreen()));
  }

  String _fcfa(int v) {
    final s = v.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
      b.write(s[i]);
    }
    return b.toString();
  }

  String _getTabTitle(int index) {
    switch (index) {
      case 0:
        return 'Accueil';
      case 1:
        return 'Stocks';
      case 2:
        return 'Atelier';
      case 3:
        return 'Ventes';
      case 4:
        return 'Vitrine';
      default:
        return 'J.COCO';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      // HEADER EXACT FIGMA / STITCH
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(72),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.95),
            boxShadow: const [BoxShadow(color: Color(0x101A2B4C), blurRadius: 8, offset: Offset(0, 1))],
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Logo + Titre
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.secondary.withValues(alpha: 0.25), width: 1.2),
                            boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
                          ),
                          child: const JcocoLogo(),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _salutation(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.2, color: AppColors.secondary),
                              ),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 250),
                                transitionBuilder: (c, a) => FadeTransition(
                                  opacity: a,
                                  child: SlideTransition(
                                    position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(a),
                                    child: c,
                                  ),
                                ),
                                child: Text(
                                  _getTabTitle(_state.activeTab),
                                  key: ValueKey(_state.activeTab),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primary, height: 1.1, letterSpacing: -0.3),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Bouton Aide + profil
                  Row(
                    children: [
                      Tooltip(
                        message: 'Aide sur cet écran',
                        child: PressionAnimee(
                          onTap: _ouvrirAide,
                          child: Container(
                            key: Reperes.aide,
                            height: 34,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(color: AppColors.secondaryFixed, borderRadius: BorderRadius.circular(17)),
                            child: const Row(
                              children: [
                                Icon(Icons.help_outline_rounded, size: 18, color: AppColors.secondary),
                                SizedBox(width: 4),
                                Text(
                                  'Aide',
                                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF390C00)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        key: Reperes.avatar,
                        onTap: () => _showProfilMenu(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFFC2532A), Color(0xFF7B290F)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.secondaryFixed, width: 2),
                            boxShadow: const [BoxShadow(color: Color(0x33A23E18), blurRadius: 8, offset: Offset(0, 3))],
                          ),
                          child: Center(
                            child: Text(
                              _initiales,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),

      // CORPS MULTI-ONGETS
      body: PileOngletsAnimee(index: _state.activeTab, children: [_buildDashboardView(), _buildStocksView(), _buildAtelierAvecSousOnglets(), _buildCaisseView(), _buildVitrineView()]),

      // BOTTOM NAVIGATION EXACTE FIGMA (5 ONGLETS)
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          boxShadow: const [BoxShadow(color: Color(0x141A2B4C), blurRadius: 16, offset: Offset(0, -4))],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 66,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(0, Icons.home_outlined, Icons.home_rounded, 'Accueil'),
                _buildNavItem(1, Icons.texture, Icons.texture, 'Stocks'),
                _buildNavItem(2, Icons.water_drop_outlined, Icons.water_drop, 'Atelier'),
                _buildNavItem(3, Icons.handshake_outlined, Icons.handshake, 'Ventes'),
                _buildNavItem(4, Icons.storefront_outlined, Icons.storefront, 'Vitrine'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData iconInactive, IconData iconActive, String label) {
    final isActive = _state.activeTab == index;
    return GestureDetector(
      key: Reperes.onglets[index],
      behavior: HitTestBehavior.opaque,
      onTap: () => _state.setActiveTab(index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(horizontal: isActive ? 18 : 10, vertical: 4),
            decoration: BoxDecoration(color: isActive ? AppColors.secondary.withValues(alpha: 0.12) : Colors.transparent, borderRadius: BorderRadius.circular(14)),
            child: AnimatedScale(
              scale: isActive ? 1.12 : 1,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutBack,
              child: Icon(isActive ? iconActive : iconInactive, color: isActive ? AppColors.secondary : AppColors.onSurfaceVariant, size: 24),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(fontSize: 11.5, fontWeight: isActive ? FontWeight.w800 : FontWeight.w500, color: isActive ? AppColors.secondary : AppColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // VUE 1 : DASHBOARD & ALERTES ANTI-RUPTURE
  // ==========================================
  Widget _buildDashboardView() {
    return ListView(
      scrollCacheExtent: const ScrollCacheExtent.pixels(4000),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        // Bannière photo de l'atelier
        ApparitionDecalee(
          index: 0,
          child: BannierePhotos(
            images: AppImages.banniere,
            hauteur: 180,
            superposition: Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(9)),
                        child: const JcocoLogo(),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'J.COCO · ART BATIK',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1.2),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'L’art du batik, l’âme de nos cultures',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, height: 1.15),
                  ),
                  const SizedBox(height: 2),
                  const Text('Créer · Partager · Inspirer — Grand-Bassam', style: TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        const ClipRRect(borderRadius: BorderRadius.all(Radius.circular(4)), child: FriseBassam(hauteur: 10)),
        const SizedBox(height: 14),
        _bandeauProchainAtelier(),
        // Carte d'accueil : salutation, date et conseil du jour
        repere(Reperes.accueil, _carteAccueil()),

        const SizedBox(height: 18),

        // RÉSUMÉ DU JOUR (calculé à partir des ventes et des réservations)
        repere(Reperes.resumeJour, _resumeDuJour()),
        const SizedBox(height: 18),

        // ALERTES ANTI-RUPTURE (calculées à partir des stocks réels)
        repere(Reperes.alertes, Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _sectionAlertes())),

        const SizedBox(height: 20),

        // PRODUCTION LIVE (lots du pipeline)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(Icons.water_drop, color: AppColors.primary, size: 18),
                SizedBox(width: 6),
                Text(
                  'Atelier en cours (Live)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
              ],
            ),
            TextButton(
              onPressed: () => _state.setActiveTab(2),
              child: Text(
                '${_state.lots.length} lot${_state.lots.length > 1 ? 's' : ''} →',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.secondary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.count(
          key: Reperes.live,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          childAspectRatio: 1.5,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: [
            _buildLiveTile(_deuxChiffres(_state.lotsALEtape(2).length), 'Lots en cirage', _metresEtape(2, 'Traçage motifs cire chaude'), Icons.draw, AppColors.primary),
            _buildLiveTile(_deuxChiffres(_state.lotsALEtape(3).length), 'En cuve', _metresEtape(3, 'Teinture indigo / ocre'), Icons.waves, AppColors.secondary),
            _buildLiveTile(_deuxChiffres(_state.lotsALEtape(4).length), 'Séchage soleil', _metresEtape(4, 'Déparaffinage, étendoir'), Icons.wb_sunny, AppColors.tertiaryFixedDim),
            _buildLiveTile(
              _deuxChiffres(_state.pieces.fold<int>(0, (t, p) => t + p.stock)),
              'Pièces prêtes',
              '${_state.pieces.where((p) => p.stock > 0).length} modèles en boutique',
              Icons.check_circle,
              AppColors.emeraldSuccess,
            ),
          ],
        ),

        const SizedBox(height: 20),

        // SECTION : COMMANDES & PARTENAIRES (Styliste Awa K. & Atelier)
        Row(
          key: Reperes.commandes,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(Icons.handshake, color: AppColors.secondary, size: 18),
                SizedBox(width: 6),
                Text(
                  'Commandes & Partenaires',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
              ],
            ),
            TextButton(
              onPressed: () => _state.setActiveTab(3),
              child: const Text(
                'Voir tout',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.secondary),
              ),
            ),
          ],
        ),

        // Carte Styliste Awa K.
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.primary,
                          child: const Text(
                            'AK',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Styliste Awa K.',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'Abidjan Fashion Week 2025',
                                style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                _numeroAwaK,
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.secondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: AppColors.secondaryFixed, borderRadius: BorderRadius.circular(12)),
                    child: const Text(
                      'En attente WhatsApp',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF390C00)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(10)),
                child: const Text('Demande : 10 pièces (4 yards) motif géométrique "Liane de Bassam" sur indigo brut dégradé.', style: TextStyle(fontSize: 12, color: AppColors.onSurface)),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 38,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => _ouvrirWhatsApp(
                    _numeroAwaK,
                    message:
                        'Bonjour Awa, ici J.COCO Atelier Batik (Grand-Bassam). '
                        'Nous avons bien reçu votre demande de 10 pièces (4 yards) motif « Liane de Bassam » '
                        'sur indigo brut dégradé.',
                  ),
                  icon: const Icon(Icons.chat, size: 14),
                  label: const Text('Répondre sur WhatsApp', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // BARRE D'ACTIONS RAPIDES TACTILE (3 BOUTONS THUMB-ZONE)
        const Text(
          'ACTIONS RAPIDES D’ATELIER',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8, color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        Row(
          key: Reperes.actionsRapides,
          children: [
            Expanded(
              child: _buildThumbAction(Icons.playlist_add, '+ Nouveau lot', AppColors.primary, () {
                _showNouveauLotModal();
              }),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildThumbAction(Icons.point_of_sale, '+ Vente rapide', AppColors.secondary, () {
                _state.setActiveTab(3);
              }),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildThumbAction(Icons.add_a_photo, '+ Vitrine', AppColors.surfaceContainerHigh, () {
                _state.setActiveTab(4);
              }, textColor: AppColors.primary),
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  String _deuxChiffres(int n) => n.toString().padLeft(2, '0');

  String _metresEtape(int etape, String defaut) {
    final lots = _state.lotsALEtape(etape);
    if (lots.isEmpty) return defaut;
    final m = lots.fold<int>(0, (t, l) => t + l.metres);
    return '$m m · ${lots.map((l) => l.motif).take(2).join(', ')}';
  }

  Widget _resumeDuJour() {
    final ventes = _state.ventesDuJour;
    final pieces = _state.piecesGrosDuJour + _state.piecesDetailDuJour;
    final ateliers = _state.reservationsDuJour(DateTime.now()).where((r) => r.statut != StatutReservation.annulee).toList();
    final personnes = ateliers.fold<int>(0, (t, r) => t + r.participants);
    Widget chiffre(String valeur, String libelle, IconData icone) => Expanded(
      child: Column(
        children: [
          Icon(icone, size: 18, color: AppColors.secondary),
          const SizedBox(height: 4),
          Text(
            valeur,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.primary),
          ),
          Text(
            libelle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10.5, color: AppColors.onSurfaceVariant),
          ),
        ],
      ),
    );
    return PressionAnimee(
      onTap: () => _ouvrirStatistiques(),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.secondaryFixed),
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.today, size: 18, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Aujourd’hui · ${DateFormat('EEE d MMM', 'fr_FR').format(DateTime.now())}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary),
                  ),
                ),
                const Text(
                  'Stats',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.secondary),
                ),
                const Icon(Icons.chevron_right, size: 18, color: AppColors.secondary),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                chiffre(_fcfa(_state.recetteDuJour), 'FCFA encaissés', Icons.payments_outlined),
                chiffre('${ventes.length}', 'vente${ventes.length > 1 ? 's' : ''}', Icons.receipt_long_outlined),
                chiffre('$pieces', 'pièce${pieces > 1 ? 's' : ''} vendue${pieces > 1 ? 's' : ''}', Icons.checkroom_outlined),
                chiffre('${ateliers.length}', ateliers.isEmpty ? 'atelier client' : 'atelier${ateliers.length > 1 ? 's' : ''} · $personnes pers.', Icons.groups_outlined),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _sectionAlertes() {
    final matieres = _state.matieres.where((m) => m.etat != 'OPTIMAL').toList()..sort((a, b) => a.ratio.compareTo(b.ratio));
    final pieces = _state.pieces.where((p) => p.enAlerte).toList()..sort((a, b) => a.stock.compareTo(b.stock));
    final total = matieres.length + pieces.length;
    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(total == 0 ? Icons.verified : Icons.warning_amber_rounded, color: total == 0 ? AppColors.emeraldSuccess : AppColors.error, size: 18),
              const SizedBox(width: 6),
              const Text(
                'Alertes Anti-Rupture',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: total == 0 ? AppColors.emeraldSuccess.withValues(alpha: 0.12) : AppColors.errorContainer, borderRadius: BorderRadius.circular(12)),
            child: Text(
              total == 0 ? 'Tout est OK' : '$total alerte${total > 1 ? 's' : ''}',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: total == 0 ? AppColors.emeraldSuccess : AppColors.onErrorContainer),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      if (total == 0)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.surfaceContainerLowest, borderRadius: BorderRadius.circular(16)),
          child: const Text('Matières premières et pièces finies au-dessus de leur seuil de sécurité.', style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
        ),
      ...matieres.map((m) {
        final c = _couleurEtat(m.etat);
        return _carteAlerte(
          couleur: c,
          niveau: m.etat,
          titre: m.nom,
          detail: 'Reste ${m.formater(m.quantite)} ${m.unite} · seuil ${m.formater(m.seuil)} ${m.unite}',
          icone: m.icone,
          progression: m.ratio.clamp(0.0, 1.0),
          action: 'Réceptionner',
          onAction: () => _dialogueReception(m),
          sousTitre: m.fournisseur.isEmpty ? null : 'Fournisseur : ${m.fournisseur}',
        );
      }),
      ...pieces.map((p) {
        final c = p.stock == 0 ? AppColors.error : const Color(0xFFF2734B);
        return _carteAlerte(
          couleur: c,
          niveau: p.etatStock.toUpperCase(),
          titre: p.nom,
          detail: p.stock == 0 ? 'Plus aucune pièce en boutique' : 'Plus que ${p.stock} pièce${p.stock > 1 ? 's' : ''} · seuil ${p.seuilAlerte}',
          icone: Icons.checkroom,
          progression: p.seuilAlerte == 0 ? 1 : (p.stock / p.seuilAlerte).clamp(0.0, 1.0),
          action: 'Lancer un lot',
          onAction: _showNouveauLotModal,
          image: p.imageUri,
        );
      }),
    ];
  }

  Widget _carteAlerte({
    required Color couleur,
    required String niveau,
    required String titre,
    required String detail,
    required IconData icone,
    required double progression,
    required String action,
    required VoidCallback onAction,
    String? sousTitre,
    String? image,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: couleur, width: 4)),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      niveau,
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: couleur, letterSpacing: 0.6),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      titre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                    const SizedBox(height: 2),
                    Text(detail, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                    if (sousTitre != null) Text(sousTitre, style: const TextStyle(fontSize: 11, color: AppColors.outline)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (image != null)
                ClipRRect(borderRadius: BorderRadius.circular(12), child: ImagePiece(image, largeur: 46, hauteur: 46))
              else
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: couleur.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: couleur.withValues(alpha: 0.25)),
                  ),
                  child: Icon(icone, color: couleur, size: 22),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: progression, minHeight: 6, backgroundColor: AppColors.surfaceContainer, valueColor: AlwaysStoppedAnimation<Color>(couleur)),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 32,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: onAction,
                  child: Text(action, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLiveTile(String number, String title, String subtitle, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 20),
              Text(
                number,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 10.5, color: AppColors.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildThumbAction(IconData icon, String label, Color bg, VoidCallback onTap, {Color textColor = Colors.white}) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: textColor,
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: EdgeInsets.zero,
        ),
        onPressed: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18),
            Text(
              label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: textColor),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // VUE 2 : STOCKS & FORMAT PHARE 4 YARDS
  // ==========================================
  Color _couleurEtat(String etat) {
    switch (etat) {
      case 'CRITIQUE':
        return AppColors.error;
      case 'URGENT':
        return const Color(0xFFF2734B);
      case 'SURVEILLANCE':
        return const Color(0xFFE0A100);
      default:
        return AppColors.emeraldSuccess;
    }
  }

  void _dialogueReception(MatierePremiere m) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: Text(
          'Réception · ${m.nom}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Quantité reçue (${m.unite})', prefixIcon: const Icon(Icons.inventory_2_outlined)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary, foregroundColor: Colors.white),
            onPressed: () {
              final q = double.tryParse(ctrl.text.replaceAll(',', '.'));
              if (q == null || q <= 0) return;
              Navigator.pop(dCtx);
              _state.enregistrerReception(m, q);
              afficherNotification(context, 'Réception enregistrée : +${m.formater(q)} ${m.unite}');
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  Widget _carteMatiere(MatierePremiere m) {
    final couleur = _couleurEtat(m.etat);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 10, offset: Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [m.couleur.withValues(alpha: 0.8), m.couleur]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(m.icone, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: couleur.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(8)),
                      child: Text(
                        m.etat,
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: couleur, letterSpacing: 0.4),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      m.nom,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(
                        style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
                        children: [
                          const TextSpan(text: 'Restant : '),
                          TextSpan(
                            text: '${m.formater(m.quantite)} ${m.unite}',
                            style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.onSurface),
                          ),
                          TextSpan(text: ' (Seuil : ${m.formater(m.seuil)} ${m.unite})'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: m.ratio.clamp(0.0, 1.0)),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (ctx, v, _) => LinearProgressIndicator(value: v, minHeight: 7, backgroundColor: AppColors.surfaceContainerHigh, valueColor: AlwaysStoppedAnimation(couleur)),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text('Fournisseur : ${m.fournisseur}', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
              ),
              GestureDetector(
                onTap: () => _dialogueReception(m),
                child: const Text(
                  'Enregistrer réception',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.secondary, decoration: TextDecoration.underline, decorationColor: AppColors.secondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStocksView() {
    return ListView(
      scrollCacheExtent: const ScrollCacheExtent.pixels(4000),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        // En-tête anti-rupture (maquette Figma)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Gestion des Stocks Anti-Rupture',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.primary, height: 1.2),
                  ),
                  SizedBox(height: 4),
                  Text('Approvisionnements et réserves d’atelier', style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton(
              key: Reperes.reappro,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                final n = _state.reapprovisionnerTout();
                afficherNotification(context, n == 0 ? 'Tous les stocks sont déjà au-dessus du seuil' : 'Tous les stocks réapprovisionnés !');
              },
              child: const Text(
                'Tout\nréapprovisionner',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, height: 1.2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ..._state.matieres.asMap().entries.map(
          (e) => ApparitionDecalee(
            key: e.key == 0 ? Reperes.premiereMatiere : null,
            index: e.key,
            child: PressionAnimee(
              onTap: () => ouvrirFormulaireMatiere(context, _state, existante: e.value),
              child: _carteMatiere(e.value),
            ),
          ),
        ),
        OutlinedButton.icon(
          key: Reperes.nouvelleMatiere,
          onPressed: () => ouvrirFormulaireMatiere(context, _state),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Nouvelle matière première', style: TextStyle(fontWeight: FontWeight.w800)),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.secondary,
            side: const BorderSide(color: AppColors.secondary, width: 1.3),
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 22),

        // Synthèse des pièces finies (calculée)
        repere(Reperes.syntheseCatalogue, _syntheseCatalogue()),
        const SizedBox(height: 18),

        Row(
          children: [
            const Expanded(
              child: Text(
                'Pièces finies · catalogue',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
            ),
            TextButton.icon(
              key: Reperes.ajouterPiece,
              onPressed: () => ouvrirFormulairePiece(context, _state),
              icon: const Icon(Icons.add_circle, color: AppColors.secondary),
              label: const Text(
                'Ajouter',
                style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.secondary),
              ),
            ),
          ],
        ),
        const Text('Touchez une pièce pour modifier son prix, son stock ou sa photo.', style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
        const SizedBox(height: 10),
        if (_state.pieces.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: const Text('Aucune pièce au catalogue. Touchez « Ajouter ».', textAlign: TextAlign.center),
          ),
        ..._state.pieces.asMap().entries.map((e) {
          final p = e.value;
          final couleur = p.stock == 0 ? AppColors.error : (p.enAlerte ? const Color(0xFFF2734B) : AppColors.emeraldSuccess);
          return ApparitionDecalee(
            key: e.key == 0 ? Reperes.premierePiece : null,
            index: e.key,
            child: PressionAnimee(
              onTap: () => ouvrirFormulairePiece(context, _state, existante: p),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                  boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 10, offset: Offset(0, 3))],
                ),
                child: Row(
                  children: [
                    ClipRRect(borderRadius: BorderRadius.circular(12), child: ImagePiece(p.imageUri, largeur: 62, hauteur: 62)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.nom,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: AppColors.primary),
                          ),
                          Text(
                            '${p.longueur}${p.motif.isEmpty ? '' : ' · ${p.motif}'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: AppColors.onSurfaceVariant),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_fcfa(p.prixUnitaire)} FCFA',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.secondary),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${p.stock} pcs',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.primary),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(color: couleur.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(7)),
                          child: Text(
                            p.etatStock,
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: couleur),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Icon(Icons.edit_outlined, size: 15, color: AppColors.outline),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _syntheseCatalogue() {
    final pieces = _state.pieces;
    final total = pieces.fold<int>(0, (t, p) => t + p.stock);
    final valeur = pieces.fold<int>(0, (t, p) => t + p.stock * p.prixUnitaire);
    final optimum = pieces.where((p) => !p.enAlerte).length;
    final bas = pieces.where((p) => p.enAlerte && p.stock > 0).length;
    final ruptures = pieces.where((p) => p.stock == 0).length;
    final n = pieces.isEmpty ? 1 : pieces.length;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.inventory_2, color: AppColors.secondaryFixedDim, size: 16),
              SizedBox(width: 6),
              Text(
                'BOUTIQUE · STOCK PRÊT À VENDRE',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primaryFixedDim, letterSpacing: 0.8),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$total',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text('pièce${total > 1 ? 's' : ''} en rayon', style: const TextStyle(color: AppColors.surfaceContainerHighest, fontSize: 12)),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _fcfa(valeur),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.secondaryFixed),
                  ),
                  const Text('FCFA DE VALEUR', style: TextStyle(fontSize: 10.5, color: Colors.white70)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Row(
                children: [
                  if (optimum > 0)
                    Expanded(
                      flex: optimum * 100 ~/ n,
                      child: Container(color: const Color(0xFF34D399)),
                    ),
                  if (bas > 0)
                    Expanded(
                      flex: bas * 100 ~/ n,
                      child: Container(color: AppColors.secondaryContainer),
                    ),
                  if (ruptures > 0)
                    Expanded(
                      flex: ruptures * 100 ~/ n,
                      child: Container(color: AppColors.error),
                    ),
                  if (pieces.isEmpty) Expanded(child: Container(color: Colors.white24)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('$optimum optimum', style: const TextStyle(fontSize: 10.5, color: Colors.white70)),
              Text('$bas seuil bas', style: const TextStyle(fontSize: 10.5, color: Colors.white70)),
              Text(
                '$ruptures rupture${ruptures > 1 ? 's' : ''}',
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.secondaryFixedDim),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // VUE 3 : ATELIER & PIPELINE DE FABRICATION
  // ==========================================
  // Onglet Atelier : Production (pipeline) | Ateliers clients (calendrier)
  Widget _buildAtelierAvecSousOnglets() {
    final i = _state.sousOngletAtelier;
    Widget bouton(int index, IconData icone, String texte) {
      final sel = i == index;
      return Expanded(
        child: GestureDetector(
          onTap: () => _state.setSousOngletAtelier(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(color: sel ? AppColors.primary : Colors.transparent, borderRadius: BorderRadius.circular(13)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icone, size: 17, color: sel ? Colors.white : AppColors.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(
                  texte,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: sel ? Colors.white : AppColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Container(
            key: Reperes.sousOnglets,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: const Color(0xFFEAE2DA), borderRadius: BorderRadius.circular(16)),
            child: Row(children: [bouton(0, Icons.factory_outlined, 'Production'), bouton(1, Icons.event_note, 'Ateliers clients')]),
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: i == 0
                ? KeyedSubtree(key: const ValueKey('prod'), child: _buildAtelierView())
                : KeyedSubtree(
                    key: const ValueKey('clients'),
                    child: AteliersClientsVue(state: _state),
                  ),
          ),
        ),
      ],
    );
  }

  // Bandeau du tableau de bord : prochain atelier client dans les 48 h
  Widget _bandeauProchainAtelier() {
    final r = _state.prochainAtelier;
    if (r == null || r.debut.difference(DateTime.now()).inHours > 48) return const SizedBox.shrink();
    final demain = r.debut.day != DateTime.now().day;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: PressionAnimee(
        onTap: () {
          _state.setSousOngletAtelier(1);
          _state.setActiveTab(2);
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [BoxShadow(color: Color(0x33031636), blurRadius: 12, offset: Offset(0, 4))],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(13)),
                child: const Icon(Icons.alarm, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${demain ? 'Atelier demain' : 'Atelier aujourd’hui'} à ${r.debut.hour.toString().padLeft(2, '0')}:${r.debut.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text('${r.client} · ${r.participants} pers. · préparation ${(r.avancementPreparation * 100).round()} %', style: const TextStyle(color: AppColors.primaryFixedDim, fontSize: 12)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white70),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAtelierView() {
    return ListView(
      scrollCacheExtent: const ScrollCacheExtent.pixels(4000),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        // Bannière Haute Saison (Jan – Juin)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.primaryContainer, borderRadius: BorderRadius.circular(18)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.wb_sunny, color: AppColors.secondaryFixed, size: 16),
                      SizedBox(width: 6),
                      Text(
                        'HAUTE SAISON (JAN – JUIN)',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.secondaryFixed, letterSpacing: 0.8),
                      ),
                    ],
                  ),
                  Text('Cadence +18%', style: TextStyle(color: Colors.white70, fontSize: 11)),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Objectif : 65 pièces',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
              ),
              const Text('42 pièces façonnées ce mois · 64% de complétion', style: TextStyle(fontSize: 12, color: AppColors.primaryFixedDim)),
              const SizedBox(height: 10),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 0.64),
                duration: const Duration(milliseconds: 1100),
                curve: Curves.easeOutCubic,
                builder: (ctx, v, _) => Container(
                  height: 8,
                  decoration: BoxDecoration(color: const Color(0x33000000), borderRadius: BorderRadius.circular(6)),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: v,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        gradient: const LinearGradient(colors: [AppColors.secondary, AppColors.ocreGold]),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Bassam Atelier n°1', style: TextStyle(fontSize: 11, color: Colors.white60)),
                  Text(
                    'Reste 23 pièces',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.secondaryFixed),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // PIPELINE DE FABRICATION (5 ÉTAPES HORIZONTALES SCROLLABLES)
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.swap_calls, color: AppColors.secondary, size: 18),
                SizedBox(width: 6),
                Text(
                  'Pipeline de Fabrication',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
              ],
            ),
            Text('5 Étapes Clés', style: TextStyle(fontSize: 12, color: AppColors.outline)),
          ],
        ),
        const SizedBox(height: 10),

        SingleChildScrollView(
          key: Reperes.pipeline,
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildPipelineStep(1, '01 · Prépa', 'Tissus Reçus', '6 rouleaux en attente', '${_state.lotsALEtape(1).length}'),
              _buildPipelineStep(2, '02 · Cirage', 'Cire d’Abeille', 'Motifs à la main', '${_state.lotsALEtape(2).length}'),
              _buildPipelineStep(3, '03 · Cuves', 'Teinture Indigo', 'Cuves #2 et #3 actives', '${_state.lotsALEtape(3).length}'),
              _buildPipelineStep(4, '04 · Séchage', 'Déparaffinage', 'Étendoir plein air', '${_state.lotsALEtape(4).length}'),
              _buildPipelineStep(5, '05 · Finition', 'Calibrage', 'Prêt pour boutique', '${_state.lotsALEtape(5).length}'),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // LOTS ASSIGNÉS À L'ÉTAPE SÉLECTIONNÉE (maquette Figma)
        AnimatedSwitcher(
          key: Reperes.lotsEtape,
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween(begin: const Offset(0.05, 0), end: Offset.zero).animate(anim),
              child: child,
            ),
          ),
          child: _carteLotsEtape(_state.activePipelineStep),
        ),

        const SizedBox(height: 20),

        // SURVEILLANCE DES CUVES
        Text(
          key: Reperes.cuves,
          'ÉTAT DES CUVES D’INDIGO & DE TEINTURE',
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.primary, letterSpacing: 0.6),
        ),
        const SizedBox(height: 10),

        _buildCuveCard('Cuve #1 · Indigo Végétal Naturel', 85, 32, AppColors.primary, 'Fermentation active'),
        _buildCuveCard('Cuve #2 · Ocre Latérite & Acacia', 42, 28, AppColors.secondary, 'Bain à recompléter'),
        _buildCuveCard('Cuve #3 · Vert Savane & Écorces', 92, 30, AppColors.emeraldSuccess, 'Prête pour immersion'),
      ],
    );
  }

  Widget _carteLotsEtape(int etape) {
    final lots = _state.lotsALEtape(etape);
    return Container(
      key: ValueKey('lots-$etape-${lots.length}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 10, offset: Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Lots assignés à l’étape $etape',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: AppColors.secondaryFixed, borderRadius: BorderRadius.circular(10)),
                child: const Text(
                  'Actif aujourd’hui',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF7B290F)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (lots.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Aucun lot à cette étape.', style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
            ),
          ...lots.map(
            (lot) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lot.id,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.secondary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          lot.motif,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary),
                        ),
                        const SizedBox(height: 2),
                        Text('Artisan : ${lot.artisan} (${lot.metres} mètres)', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () {
                      final etapeAvant = lot.etape;
                      _state.validerEtape(lot);
                      afficherNotification(context, etapeAvant >= 5 ? '« ${lot.motif} » terminé, prêt pour la boutique !' : 'Lot passé à l’étape suivante avec succès');
                    },
                    child: Text(lot.etape >= 5 ? 'Terminer' : 'Valider étape', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPipelineStep(int step, String number, String title, String sub, String badge) {
    final isActive = _state.activePipelineStep == step;
    return GestureDetector(
      onTap: () => _state.setActivePipelineStep(step),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        width: 150,
        height: 100,
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
          boxShadow: isActive ? [const BoxShadow(color: Colors.black26, blurRadius: 6)] : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  number,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isActive ? AppColors.secondaryFixed : AppColors.onSurfaceVariant),
                ),
                CircleAvatar(
                  radius: 10,
                  backgroundColor: isActive ? AppColors.secondary : AppColors.surfaceContainerHighest,
                  child: Text(
                    badge,
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: isActive ? Colors.white : AppColors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isActive ? Colors.white : AppColors.primary),
                ),
                Text(
                  sub,
                  style: TextStyle(fontSize: 10.5, color: isActive ? AppColors.primaryFixedDim : AppColors.outline),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCuveCard(String nom, int niveau, int temp, Color couleur, String statut) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: couleur, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    nom,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.primary),
                  ),
                ],
              ),
              Text(
                '$temp°C',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.secondary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Niveau du bain : $niveau%', style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant)),
              Text(
                statut,
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: couleur),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: niveau / 100, minHeight: 6, backgroundColor: Colors.grey.shade200, valueColor: AlwaysStoppedAnimation<Color>(couleur)),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // VUE 4 : CAISSE & VENTES DIRECTES (POS)
  // ==========================================
  Widget _buildCaisseView() {
    return ListView(
      scrollCacheExtent: const ScrollCacheExtent.pixels(4000),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        // Carte Recette du Jour
        Container(
          key: Reperes.recetteCaisse,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.primaryContainer, AppColors.primary]),
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.storefront, color: AppColors.tertiaryFixedDim, size: 16),
                      SizedBox(width: 6),
                      Text(
                        'RECETTE DU JOUR',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white70),
                      ),
                    ],
                  ),
                  Text(
                    'Aujourd’hui',
                    style: TextStyle(color: Color(0xFF6EE7B7), fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              PulsationSurChangement(
                declencheur: _state.recetteDuJour,
                child: Text(
                  '${_fcfa(_state.recetteDuJour)} FCFA',
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white),
                ),
              ),
              Text(
                _state.ventesDuJour.isEmpty
                    ? 'Aucune vente enregistrée aujourd’hui'
                    : '${_state.ventesDuJour.length} vente${_state.ventesDuJour.length > 1 ? 's' : ''} enregistrée${_state.ventesDuJour.length > 1 ? 's' : ''} sur ce téléphone',
                style: const TextStyle(fontSize: 11, color: AppColors.primaryFixedDim),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Grossistes', style: TextStyle(fontSize: 11, color: AppColors.secondaryFixed)),
                          Text(
                            '${_state.piecesGrosDuJour} pièce${_state.piecesGrosDuJour > 1 ? 's' : ''}',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          Text('${_yardsVendus(_state.ventesDuJour.where((v) => v.regime == 'gros'))} yards', style: const TextStyle(fontSize: 10.5, color: Colors.white70)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Détail Boutique', style: TextStyle(fontSize: 11, color: AppColors.tertiaryFixedDim)),
                          Text(
                            '${_state.piecesDetailDuJour} pièce${_state.piecesDetailDuJour > 1 ? 's' : ''}',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          Text('${_yardsVendus(_state.ventesDuJour.where((v) => v.regime != 'gros'))} yards vendus', style: const TextStyle(fontSize: 10.5, color: Colors.white70)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Sélecteur de Tarification Hybride (Détail vs Grossistes -25%)
        Container(
          key: Reperes.regimeTarif,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: AppColors.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _state.setTarifRegime('detail'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: _state.tarifRegime == 'detail' ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: _state.tarifRegime == 'detail' ? [const BoxShadow(color: Colors.black12, blurRadius: 4)] : null,
                    ),
                    child: Center(
                      child: Text(
                        'Tarif Détail (1 - 2 pcs)',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _state.tarifRegime == 'detail' ? AppColors.secondary : AppColors.onSurfaceVariant),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => _state.setTarifRegime('gros'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: _state.tarifRegime == 'gros' ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: _state.tarifRegime == 'gros' ? [const BoxShadow(color: Colors.black12, blurRadius: 4)] : null,
                    ),
                    child: Center(
                      child: Text(
                        'Tarif Gros (-25% dès 3y)',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _state.tarifRegime == 'gros' ? AppColors.secondary : AppColors.onSurfaceVariant),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Catalogue d'Articles (grille 2 colonnes, maquette Figma)
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Articles Disponibles',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary),
            ),
            Text(
              'Comptoir Bassam',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.secondary),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _state.pieces.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.68),
          itemBuilder: (ctx, i) {
            final piece = _state.pieces[i];
            return ApparitionDecalee(
              key: i == 0 ? Reperes.articles : null,
              index: i,
              child: PressionAnimee(
                onTap: () => _afficherPhotoPiece(piece),
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.grey.shade200),
                    boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 12, offset: Offset(0, 4))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Hero(tag: 'photo-${piece.id}', child: ImagePiece(piece.imageUri)),
                            Positioned(
                              top: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(8)),
                                child: Text(
                                  piece.etiquette,
                                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                                ),
                              ),
                            ),
                            if (piece.enAlerte)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(8)),
                                  child: Text(
                                    '${piece.stock} restant${piece.stock > 1 ? 's' : ''}',
                                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Colors.white),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              piece.nom,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, height: 1.2, color: AppColors.primary),
                            ),
                            const SizedBox(height: 2),
                            Text(piece.longueur, style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant)),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: Text.rich(
                                    TextSpan(
                                      children: [
                                        TextSpan(
                                          text: _fcfa(piece.prixUnitaire),
                                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.secondary),
                                        ),
                                        const TextSpan(
                                          text: ' F',
                                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.secondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Material(
                                  color: AppColors.secondary,
                                  borderRadius: BorderRadius.circular(10),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () {
                                      _state.ajouterAuPanier(piece);
                                      afficherNotification(context, '« ${piece.nom} » ajouté au panier');
                                    },
                                    child: const SizedBox(width: 34, height: 34, child: Icon(Icons.add, color: Colors.white, size: 20)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),

        // Panier d'encaissement actif
        if (_state.panier.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${_state.panier.length} article(s) au panier', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    PulsationSurChangement(
                      declencheur: _state.totalCaisse,
                      child: Text(
                        '${_state.totalCaisse} FCFA',
                        style: const TextStyle(color: AppColors.secondaryFixed, fontWeight: FontWeight.w900, fontSize: 16),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 42,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.secondary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => _showPaiementModal(),
                    child: const Text('ENCAISSER (CASH / MOBILE MONEY)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  void _showPaiementModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        String modePaiement = 'especes';
        final telClientCtrl = TextEditingController();
        return StatefulBuilder(
          builder: (ctx2, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 32 + MediaQuery.of(ctx2).viewInsets.bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Règlement Caisse',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.primary),
                      ),
                      IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
                    ],
                  ),
                  const Divider(),
                  // Récap panier
                  ..._state.panier.map(
                    (ligne) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${ligne.piece.nom} × ${ligne.quantite}',
                              style: const TextStyle(fontSize: 12, color: AppColors.onSurface),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '${ligne.total} FCFA',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('TOTAL À PAYER', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      Text(
                        '${_state.totalCaisse} FCFA',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.secondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'MODE DE PAIEMENT',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8, color: AppColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _buildModePaiementBtn('especes', 'Espèces', Icons.money, AppColors.emeraldSuccess, modePaiement, (m) => setModalState(() => modePaiement = m))),
                      const SizedBox(width: 8),
                      Expanded(child: _buildModePaiementBtn('wave', 'Wave', Icons.waves, const Color(0xFF1DC3F0), modePaiement, (m) => setModalState(() => modePaiement = m))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _buildModePaiementBtn('orange', 'Orange Money', Icons.phone_iphone, const Color(0xFFFF7900), modePaiement, (m) => setModalState(() => modePaiement = m))),
                      const SizedBox(width: 8),
                      Expanded(child: _buildModePaiementBtn('moov', 'Moov Money', Icons.wifi, AppColors.primary, modePaiement, (m) => setModalState(() => modePaiement = m))),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'WHATSAPP DU CLIENT (OPTIONNEL)',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8, color: AppColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: telClientCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      hintText: '07 88 44 22 10',
                      prefixIcon: const Icon(Icons.phone_android, size: 18),
                      isDense: true,
                      filled: true,
                      fillColor: AppColors.surfaceContainerLow,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.secondary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () async {
                        final panierSnapshot = List.from(_state.panier);
                        final totalSnapshot = _state.totalCaisse;
                        final telClient = telClientCtrl.text.trim();
                        if (modePaiement == 'wave' || modePaiement == 'orange') {
                          final recu = await showPaiementMobileSheet(context, mode: modePaiement, montant: totalSnapshot, telClient: telClient);
                          if (!recu) return; // paiement annulé : on reste sur le règlement
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                        _state.enregistrerVente(mode: modePaiement, telephoneClient: telClient);
                        _state.viderPanier();
                        _showTicketCaisse(panierSnapshot, totalSnapshot, modePaiement, telClient: telClient);
                      },
                      icon: const Icon(Icons.check_circle, size: 18),
                      label: const Text('VALIDER ET ÉMETTRE LE REÇU', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildModePaiementBtn(String mode, String label, IconData icon, Color couleur, String modeActif, ValueChanged<String> onSelect) {
    final actif = mode == modeActif;
    return GestureDetector(
      onTap: () => onSelect(mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: actif ? couleur : AppColors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: actif ? couleur : Colors.transparent, width: 2),
        ),
        child: Column(
          children: [
            Icon(icon, color: actif ? Colors.white : AppColors.onSurfaceVariant, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: actif ? Colors.white : AppColors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // VUE 5 : VITRINE & SITE WEB
  // ==========================================
  // Photo d'une pièce en grand (avec transition Hero depuis le catalogue)
  void _afficherPhotoPiece(dynamic piece) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black87,
        barrierDismissible: true,
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (ctx, anim, _) => FadeTransition(
          opacity: anim,
          child: GestureDetector(
            onTap: () => Navigator.pop(ctx),
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: SafeArea(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Hero(
                      tag: 'photo-${piece.id}',
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: ImagePiece(piece.imageUri, fit: BoxFit.contain),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      piece.nom,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text('${piece.longueur} · ${_fcfa(piece.prixUnitaire)} FCFA', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVitrineView() {
    return ListView(
      scrollCacheExtent: const ScrollCacheExtent.pixels(4000),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        // En-tête vitrine : logo + signature + contact réel
        ApparitionDecalee(
          key: Reperes.vitrineEntete,
          index: 0,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFE3CC), Color(0xFFF8C9A8)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                  child: Row(
                    children: [
                      const JcocoLogo(taille: 58),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'J.COCO',
                              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF1B1B1B), letterSpacing: 1),
                            ),
                            Text(
                              'ART BATIK · GRAND-BASSAM',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.secondary, letterSpacing: 1.4),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'L’art du batik, l’âme de nos cultures',
                              style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Color(0xFF5C3327)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF25D366),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () => _ouvrirWhatsApp(_numeroAtelier, message: 'Bonjour J.COCO !'),
                          icon: const Icon(Icons.chat, size: 16),
                          label: const Text('WhatsApp atelier', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(12)),
                        child: const Text(
                          '@atelier.batik.jcoco',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
                const FriseBassam(hauteur: 12),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'NOS CRÉATIONS',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary, letterSpacing: 0.6),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          key: Reperes.vitrineGalerie,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: AppImages.galerie.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1),
          itemBuilder: (ctx, i) => ApparitionDecalee(
            index: i + 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(AppImages.galerie[i], fit: BoxFit.cover),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'VITRINE & SITE WEB J.COCO',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary, letterSpacing: 0.6),
        ),
        const SizedBox(height: 12),
        Container(
          key: Reperes.vitrineSite,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.public, color: AppColors.primary, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'www.jcoco-batik.ci',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: AppColors.emeraldSuccess.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                    child: const Text(
                      'En Ligne',
                      style: TextStyle(color: AppColors.emeraldSuccess, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Plateforme vitrine de l’atelier de Grand-Bassam présentant les créations textiles, les réservations d’ateliers d’initiation et les demandes de partenariats de mode.',
                style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant, height: 1.4),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.secondary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () {
                        afficherNotification(context, 'Ouverture du site web J.COCO...');
                      },
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text('VISITER LE SITE WEB', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surfaceContainerHigh,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () {
                      afficherNotification(context, 'Lien copié dans le presse-papiers !');
                    },
                    icon: const Icon(Icons.share, color: AppColors.primary, size: 18),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // MENU PROFIL & DÉCONNEXION
  // ==========================================
  void _showProfilMenu() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Poignée
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
              // Avatar & infos
              Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.secondaryFixed, width: 2),
                    ),
                    child: Center(
                      child: Text(
                        _initiales,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _nomGerant,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.primary),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Text('Gérant · Atelier J.COCO Bassam', style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: AppColors.emeraldSuccess.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                          child: const Text(
                            '● Session Active',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.emeraldSuccess),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Divider(),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: AppColors.surfaceContainerHigh, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.person_outline, color: AppColors.primary, size: 20),
                ),
                title: const Text('Mon Profil', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text(widget.telephoneGerant.isEmpty ? '—' : widget.telephoneGerant, style: const TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right, color: AppColors.onSurfaceVariant),
                onTap: () {
                  Navigator.pop(ctx);
                  afficherNotification(context, 'Profil $_nomGerant');
                },
              ),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: AppColors.secondaryFixed, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.school_outlined, color: AppColors.secondary, size: 20),
                ),
                title: const Text('Tutoriels', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text('${_state.tutosVus.length} / ${tousLesTutoriels.length} suivis · un guide par fonctionnalité', style: const TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right, color: AppColors.onSurfaceVariant),
                onTap: () {
                  Navigator.pop(ctx);
                  _ouvrirTutoriels();
                },
              ),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: AppColors.surfaceContainerHigh, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.lock_outline, color: AppColors.primary, size: 20),
                ),
                title: const Text('Changer le Code PIN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                trailing: const Icon(Icons.chevron_right, color: AppColors.onSurfaceVariant),
                onTap: () {
                  Navigator.pop(ctx);
                  _changerPin();
                },
              ),
              FutureBuilder<List<Object?>>(
                future: Future.wait([BiometrieService.disponible(), _compte.infos()]),
                builder: (c, snap) {
                  final dispo = snap.data?[0] == true;
                  final infos = snap.data?[1] as InfosCompte?;
                  return StatefulBuilder(
                    builder: (c2, setT) {
                      var actif = infos?.biometrieActivee ?? false;
                      return SwitchListTile.adaptive(
                        secondary: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(color: AppColors.surfaceContainerHigh, borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.fingerprint, color: AppColors.primary, size: 20),
                        ),
                        title: const Text('Connexion par empreinte', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        subtitle: Text(dispo ? 'Ouvrir l’atelier d’un simple geste' : 'Aucune empreinte configurée sur ce téléphone', style: const TextStyle(fontSize: 12)),
                        value: actif,
                        activeThumbColor: AppColors.secondary,
                        onChanged: !dispo || infos == null
                            ? null
                            : (v) async {
                                if (v && !await BiometrieService.authentifier(raison: 'Confirmez votre empreinte pour l’activer')) return;
                                await _compte.definirBiometrie(v);
                                setT(() => actif = v);
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (mounted) afficherNotification(context, v ? 'Connexion par empreinte activée' : 'Connexion par empreinte désactivée');
                              },
                      );
                    },
                  );
                },
              ),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: AppColors.surfaceContainerHigh, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.bar_chart_rounded, color: AppColors.primary, size: 20),
                ),
                title: const Text('Historique & statistiques', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: const Text('Recette, gros / détail, meilleures ventes', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right, color: AppColors.onSurfaceVariant),
                onTap: () {
                  Navigator.pop(ctx);
                  _ouvrirStatistiques();
                },
              ),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: AppColors.surfaceContainerHigh, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.cloud_upload_outlined, color: AppColors.primary, size: 20),
                ),
                title: const Text('Sauvegarde & restauration', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: const Text('Envoyer toutes les données sur WhatsApp / Drive', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right, color: AppColors.onSurfaceVariant),
                onTap: () {
                  Navigator.pop(ctx);
                  ouvrirSauvegarde(context);
                },
              ),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: AppColors.errorContainer, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.logout, color: AppColors.error, size: 20),
                ),
                title: const Text(
                  'Se Déconnecter',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.error),
                ),
                subtitle: const Text("Fermer la session de l'atelier", style: TextStyle(fontSize: 12)),
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmerDeconnexion();
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _confirmerDeconnexion() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          "Fermer l'Atelier ?",
          style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.primary),
        ),
        content: Text('Vous allez fermer la session de $_nomGerant.\nToutes les données non sauvegardées seront perdues.', style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler', style: TextStyle(color: AppColors.onSurfaceVariant)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const AuthScreen()), (route) => false);
            },
            child: const Text('Se Déconnecter', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // MODALE NOUVEAU LOT DE BATIK
  // ==========================================
  void _showNouveauLotModal() {
    final motifs = ['Liane de Bassam', 'Géométrique Kente', 'Soleil Sassandra', 'Écorce & Cire', 'Prestige Royal', 'Dégradé Savane'];
    final artisans = ['Kouamé Brou · Chef teinturier', 'Awa Diallo · Tisserande', 'Yao Kouassi · Cirage cire', 'Fatou Koné · Finition'];
    final cuves = ['Cuve #1 · Indigo Végétal (85%)', 'Cuve #2 · Ocre Latérite (42%)', 'Cuve #3 · Vert Savane (92%)'];

    String? motifSelectionne;
    String? artisanSelectionne;
    String? cuveSelectionnee;
    final longueurController = TextEditingController(text: '4');
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx2, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.of(ctx2).viewInsets.bottom + 24),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
                                child: const Icon(Icons.playlist_add, color: Colors.white, size: 18),
                              ),
                              const SizedBox(width: 10),
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'ATELIER J.COCO',
                                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.secondary, letterSpacing: 0.6),
                                  ),
                                  Text(
                                    'Nouveau Lot Batik',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.primary),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'MOTIF',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.6, color: AppColors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        value: motifSelectionne,
                        decoration: InputDecoration(
                          hintText: 'Choisir un motif batik...',
                          prefixIcon: const Icon(Icons.palette_outlined, size: 18),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        ),
                        items: motifs
                            .map(
                              (m) => DropdownMenuItem(
                                value: m,
                                child: Text(m, style: const TextStyle(fontSize: 13)),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setModalState(() => motifSelectionne = v),
                        validator: (v) => v == null ? 'Sélectionnez un motif' : null,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'LONGUEUR (YARDS)',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.6, color: AppColors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: longueurController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.straighten, size: 18),
                                suffixText: 'yards',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                              ),
                              validator: (v) => (v == null || v.isEmpty) ? 'Requis' : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ...['4', '6', '8'].map(
                            (y) => GestureDetector(
                              onTap: () => setModalState(() => longueurController.text = y),
                              child: Container(
                                margin: const EdgeInsets.only(left: 4),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(color: longueurController.text == y ? AppColors.secondary : AppColors.surfaceContainerHigh, borderRadius: BorderRadius.circular(8)),
                                child: Text(
                                  '$y Y',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: longueurController.text == y ? Colors.white : AppColors.onSurfaceVariant),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'ARTISAN ASSIGNÉ',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.6, color: AppColors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        value: artisanSelectionne,
                        decoration: InputDecoration(
                          hintText: 'Assigner un artisan...',
                          prefixIcon: const Icon(Icons.person_outline, size: 18),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        ),
                        items: artisans
                            .map(
                              (a) => DropdownMenuItem(
                                value: a,
                                child: Text(a, style: const TextStyle(fontSize: 13)),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setModalState(() => artisanSelectionne = v),
                        validator: (v) => v == null ? 'Assignez un artisan' : null,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        "CUVE D'IMMERSION",
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.6, color: AppColors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        value: cuveSelectionnee,
                        decoration: InputDecoration(
                          hintText: 'Sélectionner la cuve...',
                          prefixIcon: const Icon(Icons.water_drop_outlined, size: 18),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        ),
                        items: cuves
                            .map(
                              (c) => DropdownMenuItem(
                                value: c,
                                child: Text(c, style: const TextStyle(fontSize: 12)),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setModalState(() => cuveSelectionnee = v),
                        validator: (v) => v == null ? 'Choisissez une cuve' : null,
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () {
                            if (formKey.currentState!.validate()) {
                              final motif = motifSelectionne!;
                              final longueur = longueurController.text;
                              final artisan = artisanSelectionne!;
                              Navigator.pop(ctx);
                              final lot = _state.lancerLot(motif: motif, artisan: artisan.split(' · ').first, metres: ((int.tryParse(longueur) ?? 4) * 0.9144).round());
                              _state.setSousOngletAtelier(0);
                              _state.setActiveTab(2);
                              afficherNotification(context, 'Lot ${lot.id} « $motif » lancé à l’étape Prépa');
                            }
                          },
                          icon: const Icon(Icons.rocket_launch, size: 18),
                          label: const Text('LANCER LA PRODUCTION', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ==========================================
  // TICKET DE CAISSE NUMÉRIQUE
  // ==========================================
  void _showTicketCaisse(List<dynamic> panier, int total, String modePaiement, {String telClient = ''}) {
    final now = DateTime.now();
    final dateStr = '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
    final heureStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    const libellesModes = {'especes': 'Espèces (Cash)', 'wave': 'Wave', 'orange': 'Orange Money', 'moov': 'Moov Money'};
    final modeLabel = libellesModes[modePaiement] ?? modePaiement;
    final numRecu = 'JC-${now.millisecondsSinceEpoch.toString().substring(7)}';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (ctx2, scrollCtrl) {
            return SingleChildScrollView(
              controller: scrollCtrl,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
                child: Column(
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Reçu de Vente',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.primary),
                          ),
                          IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBF4),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 4))],
                        ),
                        child: Column(
                          children: [
                            // En-tête ticket (fond primary)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
                              ),
                              child: Column(
                                children: [
                                  const Text(
                                    '★ J.COCO ATELIER BATIK ★',
                                    style: TextStyle(color: AppColors.secondaryFixed, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1.0),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text("Grand-Bassam, Côte d'Ivoire", style: TextStyle(color: Colors.white70, fontSize: 12)),
                                  const Text('Tél : +225 01 60 84 53 04', style: TextStyle(color: Colors.white60, fontSize: 11)),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'N° $numRecu',
                                        style: const TextStyle(color: AppColors.primaryFixedDim, fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                      Text('$dateStr  $heureStr', style: const TextStyle(color: AppColors.primaryFixedDim, fontSize: 11)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // Découpe zigzag simulée
                            Row(
                              children: List.generate(20, (i) => Expanded(child: Container(height: 6, color: i.isEven ? const Color(0xFFFFFBF4) : AppColors.primary))),
                            ),
                            // Corps du ticket
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'ARTICLES',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8, color: AppColors.onSurfaceVariant),
                                  ),
                                  const SizedBox(height: 8),
                                  const Divider(height: 1),
                                  const SizedBox(height: 8),
                                  ...panier.map(
                                    (ligne) => Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 4),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            flex: 3,
                                            child: Text(
                                              ligne.piece.nom,
                                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Expanded(
                                            flex: 1,
                                            child: Text(
                                              '× ${ligne.quantite}',
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                              '${ligne.total} F',
                                              textAlign: TextAlign.right,
                                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Divider(height: 1, color: Colors.black26),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'TOTAL PAYÉ',
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.primary),
                                      ),
                                      Text(
                                        '$total FCFA',
                                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.secondary),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text('Mode de paiement', style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                                      Text(
                                        modeLabel,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                                      ),
                                    ],
                                  ),
                                  if (telClient.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text('Client (WhatsApp)', style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                                        Text(
                                          telClient,
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                                        ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                  const Center(
                                    child: Text('- - - - - - - - - - - - - - -', style: TextStyle(color: Colors.grey, letterSpacing: 2, fontSize: 11)),
                                  ),
                                  const SizedBox(height: 8),
                                  const Center(
                                    child: Text(
                                      'Merci pour votre confiance !\nArtisanat authentique de Grand-Bassam',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant, height: 1.5),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Center(
                                    child: Text(
                                      'www.jcoco-batik.ci',
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.secondary),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.secondary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: () async {
                                final numero = telClient.isNotEmpty ? telClient : await _demanderNumeroClient();
                                if (numero == null || !mounted) return;
                                final lignes = panier.map((l) => '• ${l.piece.nom} × ${l.quantite} : ${l.total} FCFA').join('\n');
                                final message =
                                    '★ J.COCO ATELIER BATIK ★\n'
                                    'Reçu N° $numRecu du $dateStr à $heureStr\n\n'
                                    '$lignes\n\n'
                                    'TOTAL PAYÉ : $total FCFA\n'
                                    'Paiement : $modeLabel\n\n'
                                    'Merci pour votre confiance !\n'
                                    'Artisanat authentique de Grand-Bassam';
                                if (ctx.mounted) Navigator.pop(ctx);
                                await _ouvrirWhatsApp(numero, message: message);
                              },
                              icon: const Icon(Icons.share, size: 16),
                              label: const Text('WhatsApp', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppColors.primary, width: 1.5),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: () => Navigator.pop(ctx),
                              icon: const Icon(Icons.add_shopping_cart, size: 16, color: AppColors.primary),
                              label: const Text(
                                'Nouvelle Vente',
                                style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
