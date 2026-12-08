import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../widgets/jcoco_visuels.dart';
import 'main_shell.dart';
import '../services/compte_service.dart';
import '../services/biometrie_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  // Par défaut, le Gérant commence par s'inscrire (si premier lancement)
  bool _isLoginTab = false;
  bool _gerantEstInscrit = false;

  // Compte du Gérant : les secrets restent dans le coffre sécurisé du téléphone
  final CompteService _compte = CompteService();
  String _nomGerant = 'Gérant';
  String _telGerant = '+225 01 60 84 53 04';
  String _questionSecreteGerant = 'Nom de votre premier motif batik ?';
  bool _biometrieDispo = false;
  bool _biometrieActivee = false;
  bool _verificationEnCours = false;
  bool _propositionEmpreinteFaite = false;

  // État de connexion
  String _selectedRole = 'maitre'; // 'maitre' | 'artisan'
  String _pinSaisi = '';
  bool _modeConnexionMotDePasse = false;
  final _passwordLoginController = TextEditingController();
  bool _obscureLoginPassword = true;

  // Formulaire d'inscription du Gérant
  final _nomController = TextEditingController(text: 'Maître Jean Kouadio');
  final _telController = TextEditingController(text: '+225 01 60 84 53 04');
  final _passwordRegController = TextEditingController();
  final _pinRegController = TextEditingController();
  final _pinConfirmController = TextEditingController();
  final _reponseSecuriteController = TextEditingController();
  bool _obscureRegPassword = true;

  final List<String> _questionsDisponibles = [
    'Nom de votre premier motif batik ?',
    'Quartier d’enfance à Grand-Bassam ?',
    'Numéro de votre cuve de prédilection ?',
    'Année d’initiation à la cire chaude ?',
  ];

  @override
  void initState() {
    super.initState();
    _chargerCompte();
  }

  /// Au lancement : un compte existe-t-il déjà sur ce téléphone ?
  Future<void> _chargerCompte() async {
    final infos = await _compte.infos();
    final dispo = await BiometrieService.disponible();
    if (!mounted) return;
    setState(() {
      _biometrieDispo = dispo;
      if (infos != null) {
        _gerantEstInscrit = true;
        _isLoginTab = true;
        _nomGerant = infos.nom;
        _telGerant = infos.telephone;
        _questionSecreteGerant = infos.question.isEmpty ? _questionSecreteGerant : infos.question;
        _biometrieActivee = infos.biometrieActivee;
      }
    });
    // Connexion rapide : la fenêtre d'empreinte s'ouvre directement.
    if (infos != null && dispo && infos.biometrieActivee) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _connexionEmpreinte());
    }
  }

  String _messageEchec(ResultatVerification r, String quoi) {
    if (r.estBloque) {
      final s = r.bloqueEncore!.inSeconds.clamp(1, 3600);
      return 'Trop d’essais. Réessayez dans $s s.';
    }
    return '$quoi incorrect · ${r.essaisRestants} essai${r.essaisRestants > 1 ? 's' : ''} restant${r.essaisRestants > 1 ? 's' : ''}.';
  }

  void _onPressDigit(String digit) {
    if (_verificationEnCours || _pinSaisi.length >= 4) return;
    setState(() => _pinSaisi += digit);
    if (_pinSaisi.length == 4) _verifierPin();
  }

  Future<void> _verifierPin() async {
    setState(() => _verificationEnCours = true);
    final r = await _compte.verifierPin(_pinSaisi);
    if (!mounted) return;
    setState(() {
      _verificationEnCours = false;
      if (!r.succes) _pinSaisi = '';
    });
    if (r.succes) {
      await _apresConnexionReussie();
    } else {
      _showToast(r.estBloque ? 'Accès bloqué' : 'Code PIN incorrect', _messageEchec(r, 'PIN'), isError: true);
    }
  }

  /// Connexion par empreinte digitale.
  Future<void> _connexionEmpreinte() async {
    if (!_gerantEstInscrit) return;
    if (!_biometrieDispo) {
      _showToast('Empreinte indisponible', 'Aucune empreinte n’est configurée sur ce téléphone. Utilisez votre code PIN.', isError: true);
      return;
    }
    if (!_biometrieActivee) {
      _showToast('Empreinte non activée', 'Connectez-vous une fois avec votre code PIN pour activer l’empreinte.');
      return;
    }
    final ok = await BiometrieService.authentifier();
    if (!mounted) return;
    if (ok) {
      _showToast('Empreinte reconnue', 'Bienvenue $_nomGerant.');
      Future.delayed(const Duration(milliseconds: 500), _openApp);
    }
  }

  /// Après un PIN ou un mot de passe correct : propose d'activer l'empreinte.
  Future<void> _apresConnexionReussie() async {
    if (_biometrieDispo && !_biometrieActivee && !_propositionEmpreinteFaite) {
      _propositionEmpreinteFaite = true;
      final activer = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          icon: const Icon(Icons.fingerprint, size: 40, color: AppColors.secondary),
          title: const Text('Connexion rapide', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.primary)),
          content: const Text('Voulez-vous ouvrir l’atelier avec votre empreinte digitale la prochaine fois ?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Plus tard')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(d, true),
              child: const Text('Activer'),
            ),
          ],
        ),
      );
      if (activer == true && await BiometrieService.authentifier(raison: 'Confirmez votre empreinte pour l’activer')) {
        await _compte.definirBiometrie(true);
        _biometrieActivee = true;
        if (mounted) _showToast('Empreinte activée', 'Votre prochaine connexion se fera en un geste.');
      }
    }
    if (!mounted) return;
    _showToast('Session validée', 'Bienvenue $_nomGerant.');
    Future.delayed(const Duration(milliseconds: 600), _openApp);
  }

  void _onClearPin() {
    setState(() {
      _pinSaisi = '';
    });
  }

  void _openApp() {
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => MainShell(nomGerant: _nomGerant, telephoneGerant: _telGerant)),
      );
    }
  }

  void _showToast(String title, String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? AppColors.error : const Color(0xFF7B290F),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
            Icon(
              isError ? Icons.warning_amber_rounded : Icons.check_circle_outline,
              color: AppColors.ocreGold,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
                  ),
                  Text(
                    message,
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Traitement Inscription Gérant
  Future<void> _handleInscriptionGerant() async {
    if (_gerantEstInscrit) {
      _showToast('Compte existant', 'Un compte Gérant existe déjà sur ce téléphone. Utilisez « PIN / mot de passe oublié ? » en cas d’oubli.', isError: true);
      return;
    }
    final nom = _nomController.text.trim();
    final mdp = _passwordRegController.text;
    final pin = _pinRegController.text;
    final pinConfirm = _pinConfirmController.text;
    final reponse = _reponseSecuriteController.text.trim();

    if (nom.isEmpty) {
      _showToast('Champ requis', 'Veuillez renseigner votre nom complet.', isError: true);
      return;
    }
    if (mdp.length < 4) {
      _showToast('Mot de passe trop court', 'Le mot de passe doit comporter au moins 4 caractères.', isError: true);
      return;
    }
    if (!RegExp(r'^\d{4}$').hasMatch(pin) || pin != pinConfirm) {
      _showToast('Erreur PIN', 'Les codes PIN à 4 chiffres ne correspondent pas.', isError: true);
      return;
    }
    if (reponse.isEmpty) {
      _showToast('Question secrète', 'Veuillez saisir votre réponse personnelle de sécurité.', isError: true);
      return;
    }

    // Enregistrement chiffré dans le coffre sécurisé du téléphone
    await _compte.inscrire(
      nom: nom,
      telephone: _telController.text.trim(),
      motDePasse: mdp,
      pin: pin,
      question: _questionSecreteGerant,
      reponse: reponse,
    );
    _passwordRegController.clear();
    _pinRegController.clear();
    _pinConfirmController.clear();
    _reponseSecuriteController.clear();
    if (!mounted) return;
    setState(() {
      _nomGerant = nom;
      _telGerant = _telController.text.trim();
      _gerantEstInscrit = true;
      _isLoginTab = true; // Bascule immédiate vers la connexion
      _pinSaisi = '';
    });

    _showToast(
      'Inscription réussie !',
      'Bienvenue $_nomGerant. Votre compte Gérant est prêt. Déverrouillez avec votre PIN.',
    );
  }

  // Connexion via mot de passe (alternative au PIN)
  Future<void> _handleConnexionParMotDePasse() async {
    final mdp = _passwordLoginController.text;
    if (mdp.isEmpty) {
      _showToast('Mot de passe requis', 'Veuillez saisir votre mot de passe.', isError: true);
      return;
    }
    final r = await _compte.verifierMotDePasse(mdp);
    if (!mounted) return;
    if (r.succes) {
      _passwordLoginController.clear();
      await _apresConnexionReussie();
    } else {
      _showToast(r.estBloque ? 'Accès bloqué' : 'Mot de passe incorrect', _messageEchec(r, 'Mot de passe'), isError: true);
    }
  }

  // Récupération en cas d'oubli : question secrète, puis nouveau PIN / mot de passe
  void _showRecuperationPinModal() {
    if (!_gerantEstInscrit) {
      _showToast('Aucun compte', 'Créez d’abord le compte Gérant.', isError: true);
      return;
    }
    final reponseCtrl = TextEditingController();
    final pinCtrl = TextEditingController();
    final pinConfCtrl = TextEditingController();
    final mdpCtrl = TextEditingController();
    var etape = 1;
    String? erreur;
    var enCours = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF7F2ED),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) {
          Future<void> verifierReponse() async {
            if (reponseCtrl.text.trim().isEmpty) return;
            setM(() => enCours = true);
            final r = await _compte.verifierReponse(reponseCtrl.text);
            setM(() {
              enCours = false;
              if (r.succes) {
                etape = 2;
                erreur = null;
              } else {
                erreur = _messageEchec(r, 'Réponse');
              }
            });
          }

          Future<void> enregistrer() async {
            final pin = pinCtrl.text;
            final mdp = mdpCtrl.text;
            if (!RegExp(r'^\d{4}$').hasMatch(pin) || pin != pinConfCtrl.text) {
              setM(() => erreur = 'Les deux codes PIN (4 chiffres) doivent être identiques.');
              return;
            }
            if (mdp.isNotEmpty && mdp.length < 4) {
              setM(() => erreur = 'Le mot de passe doit comporter au moins 4 caractères.');
              return;
            }
            await _compte.reinitialiser(nouveauPin: pin, nouveauMotDePasse: mdp.isEmpty ? null : mdp);
            if (ctx.mounted) Navigator.pop(ctx);
            if (!mounted) return;
            _showToast('Accès rétabli', mdp.isEmpty ? 'Votre nouveau code PIN est enregistré.' : 'Nouveau code PIN et nouveau mot de passe enregistrés.');
            setState(() {
              _pinSaisi = '';
              _modeConnexionMotDePasse = false;
            });
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(12)),
                        child: Icon(etape == 1 ? Icons.shield_outlined : Icons.lock_reset, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(etape == 1 ? 'Récupérer mon accès' : 'Nouveaux identifiants',
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.primary)),
                      ),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Indicateur d'étape
                  Row(
                    children: [1, 2]
                        .map((i) => Expanded(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                height: 5,
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                decoration: BoxDecoration(
                                  color: i <= etape ? AppColors.secondary : const Color(0xFFE5D9CF),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  if (etape == 1) ...[
                    const Text('Répondez à la question choisie lors de la création du compte Gérant.',
                        style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE9DED5))),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('QUESTION PERSONNELLE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.6, color: AppColors.secondary)),
                          const SizedBox(height: 4),
                          Text(_questionSecreteGerant, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primary)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: reponseCtrl,
                      autofocus: true,
                      onSubmitted: (_) => verifierReponse(),
                      decoration: InputDecoration(
                        labelText: 'Votre réponse secrète',
                        helperText: 'Majuscules et accents ne comptent pas',
                        errorText: erreur,
                        prefixIcon: iconeChamp(Icons.key),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.secondary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: enCours ? null : verifierReponse,
                        child: enCours
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Text('VÉRIFIER MA RÉPONSE', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ] else ...[
                    const Text('Réponse correcte. Choisissez un nouveau code PIN (et, si vous le souhaitez, un nouveau mot de passe).',
                        style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: pinCtrl,
                            autofocus: true,
                            obscureText: true,
                            obscuringCharacter: '●',
                            maxLength: 4,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 8),
                            decoration: const InputDecoration(labelText: 'Nouveau PIN', counterText: ''),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: pinConfCtrl,
                            obscureText: true,
                            obscuringCharacter: '●',
                            maxLength: 4,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 8),
                            decoration: const InputDecoration(labelText: 'Confirmation', counterText: ''),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: mdpCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Nouveau mot de passe (facultatif)',
                        helperText: 'Laissez vide pour garder l’actuel',
                        prefixIcon: iconeChamp(Icons.lock_outline),
                      ),
                    ),
                    if (erreur != null) ...[
                      const SizedBox(height: 8),
                      Text(erreur!, style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.emeraldSuccess,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: enregistrer,
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('ENREGISTRER', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _nomController.dispose();
    _telController.dispose();
    _passwordRegController.dispose();
    _pinRegController.dispose();
    _pinConfirmController.dispose();
    _reponseSecuriteController.dispose();
    _passwordLoginController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F2ED),
      body: SafeArea(
        child: Column(
          children: [
            // HEADER TERRACOTTA ARTISANAL
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFB24822), AppColors.secondary],
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(color: Color(0x33B24822), blurRadius: 16, offset: Offset(0, 6)),
                ],
              ),
              child: Stack(
                children: [
                  // Vidéo de l'atelier en boucle, visible pendant l'inscription
                  Positioned.fill(
                    child: AnimatedOpacity(
                      opacity: _isLoginTab ? 0 : 1,
                      duration: const Duration(milliseconds: 500),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          VideoFond(
                            video: AppImages.videoInscription,
                            imageSecours: AppImages.tamponsAdinkra,
                            actif: !_isLoginTab,
                          ),
                          // Voile terracotta : garde la couleur J.COCO et la lisibilité
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xA6B24822), Color(0x40A23E18), Color(0xB3A23E18)],
                                stops: [0, 0.5, 1],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Ligne supérieure avec Badge et Bouton Retour Inscription
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                            ),
                            padding: const EdgeInsets.all(4),
                            child: const JcocoLogo(surFondSombre: true),
                          ),
                          const SizedBox(width: 10),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'J.COCO ATELIER',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              Text(
                                'Manufacture Grand-Bassam',
                                style: TextStyle(
                                  color: Color(0xFFFFEAD9),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      // Bouton retour si sur inscription et gérant déjà inscrit
                      if (!_isLoginTab && _gerantEstInscrit)
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _isLoginTab = true;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.arrow_back, size: 12, color: Colors.white),
                                SizedBox(width: 4),
                                Text(
                                  'Connexion',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _isLoginTab ? 'Connexion à l’Atelier' : 'Inscription du Gérant d’Atelier',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      shadows: [Shadow(color: Color(0x99000000), blurRadius: 8)],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isLoginTab
                        ? 'Accédez au tableau de bord, stocks, cuves et ventes.'
                        : 'Créez votre accès Maître d’Atelier (Mot de passe, code PIN et question secrète).',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      shadows: [Shadow(color: Color(0xB3000000), blurRadius: 6)],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Commutateur Onglets (Connexion / Inscription)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0x66501806),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              if (!_gerantEstInscrit) {
                                _showToast('Inscription requise', 'Veuillez d’abord créer le compte Gérant ci-dessous.');
                                return;
                              }
                              setState(() => _isLoginTab = true);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: _isLoginTab ? Colors.white : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: _isLoginTab ? [const BoxShadow(color: Colors.black12, blurRadius: 4)] : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.lock_open,
                                    size: 13,
                                    color: _isLoginTab ? AppColors.secondary : Colors.white70,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Connexion',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: _isLoginTab ? AppColors.secondary : Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              if (_gerantEstInscrit) {
                                _showToast('Compte existant', 'Un seul compte Gérant par téléphone. Utilisez « PIN / mot de passe oublié ? » en cas d’oubli.');
                                return;
                              }
                              setState(() => _isLoginTab = false);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: !_isLoginTab ? Colors.white : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: !_isLoginTab ? [const BoxShadow(color: Colors.black12, blurRadius: 4)] : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.badge_outlined,
                                    size: 13,
                                    color: !_isLoginTab ? AppColors.secondary : Colors.white70,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Inscription Gérant',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: !_isLoginTab ? AppColors.secondary : Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
                  ),
                ],
              ),
            ),

            // CONTENU DU FORMULAIRE DÉROULANT
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _isLoginTab ? _buildConnexionView() : _buildInscriptionGerantView(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // VUE 1 : FORMULAIRE D'INSCRIPTION DU GÉRANT
  // ==========================================
  Widget _buildInscriptionGerantView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Bannière explicative
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF3C7),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: const Row(
            children: [
              Icon(Icons.admin_panel_settings_outlined, color: AppColors.secondary, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Compte Responsable d’Atelier : ce profil détient les droits d’accès totaux (stocks, cuves, recettes et caisse).',
                  style: TextStyle(fontSize: 12, color: Color(0xFF78350F), height: 1.3),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 1. Nom & Téléphone
        const Text('IDENTITÉ DU RESPONSABLE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.6, color: AppColors.onSurfaceVariant)),
        const SizedBox(height: 6),
        TextField(
          controller: _nomController,
          decoration: InputDecoration(
            labelText: 'Nom complet du Gérant',
            prefixIcon: iconeChamp(Icons.person_outline),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _telController,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: 'Téléphone / WhatsApp Atelier',
            prefixIcon: iconeChamp(Icons.phone_outlined),
          ),
        ),

        const SizedBox(height: 18),

        // 2. Mot de Passe (Caractères)
        const Text('SÉCURITÉ PRINCIPALE (MOT DE PASSE)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.6, color: AppColors.onSurfaceVariant)),
        const SizedBox(height: 6),
        TextField(
          controller: _passwordRegController,
          obscureText: _obscureRegPassword,
          decoration: InputDecoration(
            labelText: 'Mot de passe',
            hintText: 'Ex : Jcoco2026@Bassam',
            helperText: 'Lettres et chiffres, 4 caractères minimum',
            prefixIcon: iconeChamp(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(_obscureRegPassword ? Icons.visibility_off : Icons.visibility, size: 18),
              onPressed: () => setState(() => _obscureRegPassword = !_obscureRegPassword),
            ),
          ),
        ),

        const SizedBox(height: 18),

        // 3. Code PIN Atelier (4 chiffres)
        const Text('DÉVERROUILLAGE NOMADE (CODE PIN 4 CHIFFRES)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.6, color: AppColors.onSurfaceVariant)),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _pinRegController,
                obscureText: true,
                maxLength: 4,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 10, color: AppColors.primary),
                obscuringCharacter: '●',
                decoration: const InputDecoration(
                  labelText: 'Code PIN',
                  hintText: '····',
                  counterText: '',
                  floatingLabelAlignment: FloatingLabelAlignment.center,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _pinConfirmController,
                obscureText: true,
                maxLength: 4,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 10, color: AppColors.primary),
                obscuringCharacter: '●',
                decoration: const InputDecoration(
                  labelText: 'Confirmation',
                  hintText: '····',
                  counterText: '',
                  floatingLabelAlignment: FloatingLabelAlignment.center,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),

        // 4. Question Secrète Personnelle & Réponse
        const Text('QUESTION PERSONNELLE DE RÉCUPÉRATION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.6, color: AppColors.onSurfaceVariant)),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: _questionSecreteGerant,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Sélectionnez votre question secrète',
            prefixIcon: iconeChamp(Icons.help_outline),
          ),
          items: _questionsDisponibles.map((q) {
            return DropdownMenuItem<String>(value: q, child: Text(q, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis));
          }).toList(),
          onChanged: (val) {
            if (val != null) setState(() => _questionSecreteGerant = val);
          },
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _reponseSecuriteController,
          decoration: InputDecoration(
            labelText: 'Votre réponse secrète personnelle',
            hintText: 'Ex: Liane de Bassam',
            prefixIcon: iconeChamp(Icons.security),
          ),
        ),

        const SizedBox(height: 24),

        // Bouton de Validation
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.secondary,
              foregroundColor: Colors.white,
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: _handleInscriptionGerant,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle_outline, size: 18),
                SizedBox(width: 8),
                Text('ENREGISTRER LE COMPTE GÉRANT', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.5)),
              ],
            ),
          ),
        ),

        if (_gerantEstInscrit) ...[
          const SizedBox(height: 10),
          Center(
            child: TextButton.icon(
              onPressed: () => setState(() => _isLoginTab = true),
              icon: const Icon(Icons.arrow_back, size: 14, color: AppColors.secondary),
              label: const Text(
                'Compte déjà existant ? Aller à la connexion',
                style: TextStyle(color: AppColors.secondary, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
      ],
    );
  }

  // ==========================================
  // VUE 2 : CONNEXION DU GÉRANT (PIN OU MOT DE PASSE)
  // ==========================================
  Widget _buildConnexionView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Sélecteur de profil
        const Text(
          'PROFIL D’ACCÈS À L’ATELIER',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8, color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedRole = 'maitre'),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _selectedRole == 'maitre' ? AppColors.secondary.withValues(alpha: 0.08) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _selectedRole == 'maitre' ? AppColors.secondary : Colors.grey.shade300,
                      width: _selectedRole == 'maitre' ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.secondary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.workspace_premium, color: Colors.white, size: 16),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_nomGerant, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
                            const Text('Gérant / Responsable', style: TextStyle(fontSize: 10.5, color: AppColors.secondary, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedRole = 'artisan'),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _selectedRole == 'artisan' ? AppColors.primary.withValues(alpha: 0.08) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _selectedRole == 'artisan' ? AppColors.primary : Colors.grey.shade300,
                      width: _selectedRole == 'artisan' ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.brush, color: Colors.white, size: 16),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Équipe', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12), overflow: TextOverflow.ellipsis),
                            Text('Artisans teinturiers', style: TextStyle(fontSize: 10.5, color: AppColors.primary, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),

        // Bascule entre PIN et Mot de Passe
        if (!_modeConnexionMotDePasse) ...[
          // MODE 1 : PAVÉ NUMÉRIQUE PIN
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2))],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Row(
                        children: [
                          Icon(Icons.dialpad, size: 14, color: AppColors.secondary),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text('Code PIN Gérant', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                      onPressed: () => setState(() => _modeConnexionMotDePasse = true),
                      child: const Text('Utiliser mot de passe', style: TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Bulles de saisie PIN
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (index) {
                    final isFilled = index < _pinSaisi.length;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isFilled ? AppColors.primary : Colors.transparent,
                        border: Border.all(
                          color: isFilled ? AppColors.primary : Colors.grey.shade400,
                          width: 2,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 14),

                // Grille de touches 1..9, Empreinte, 0, Effacer
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  childAspectRatio: 2.1,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 8,
                  children: [
                    ...['1', '2', '3', '4', '5', '6', '7', '8', '9'].map(
                      (d) => ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF7F7F7),
                          foregroundColor: Colors.black87,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: Colors.grey.shade200),
                          ),
                        ),
                        onPressed: () => _onPressDigit(d),
                        child: Text(d, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    // Empreinte Biométrique
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.ocre.withValues(alpha: 0.12),
                        foregroundColor: AppColors.secondary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: AppColors.ocre.withValues(alpha: 0.3)),
                        ),
                      ),
                      onPressed: _connexionEmpreinte,
                      child: Icon(
                        Icons.fingerprint,
                        size: 22,
                        color: _biometrieDispo && _biometrieActivee ? AppColors.secondary : AppColors.outline,
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF7F7F7),
                        foregroundColor: Colors.black87,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                      ),
                      onPressed: () => _onPressDigit('0'),
                      child: const Text('0', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF0F0F0),
                        foregroundColor: Colors.grey.shade700,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _onClearPin,
                      child: const Icon(Icons.backspace_outlined, size: 16),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ] else ...[
          // MODE 2 : CONNEXION PAR MOT DE PASSE
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Saisie du Mot de Passe Gérant', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    TextButton(
                      style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                      onPressed: () => setState(() => _modeConnexionMotDePasse = false),
                      child: const Text('Utiliser Code PIN', style: TextStyle(fontSize: 11, color: AppColors.secondary, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _passwordLoginController,
                  obscureText: _obscureLoginPassword,
                  decoration: InputDecoration(
                    labelText: 'Mot de passe',
                    prefixIcon: iconeChamp(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscureLoginPassword ? Icons.visibility_off : Icons.visibility, size: 18),
                      onPressed: () => setState(() => _obscureLoginPassword = !_obscureLoginPassword),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF9F9F9),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _handleConnexionParMotDePasse,
                    child: const Text('VALIDER LE MOT DE PASSE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 12),

        // Lien Code PIN Oublié (ouvre la question secrète)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(Icons.check_box, color: AppColors.secondary, size: 16),
                SizedBox(width: 6),
                Text('Mémoriser cet appareil', style: TextStyle(fontSize: 12, color: Colors.black54)),
              ],
            ),
            GestureDetector(
              onTap: _showRecuperationPinModal,
              child: const Text(
                'PIN / mot de passe oublié ?',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.secondary),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // Bouton Ouvrir l'Atelier
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.secondary,
              foregroundColor: Colors.white,
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: () {
              if (_modeConnexionMotDePasse) {
                _handleConnexionParMotDePasse();
              } else if (_biometrieDispo && _biometrieActivee) {
                _connexionEmpreinte();
              } else {
                _showToast('Code PIN requis', 'Saisissez votre code PIN à 4 chiffres pour ouvrir l’atelier.', isError: true);
              }
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.login, size: 16, color: AppColors.ocreGold),
                SizedBox(width: 8),
                Text('OUVRIR L’ATELIER MOBILE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
