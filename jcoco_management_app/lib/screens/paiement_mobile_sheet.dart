import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/paiement_config.dart';
import '../models/recu.dart';
import '../services/app_state.dart';
import '../services/paiement_mobile_service.dart';
import '../services/whatsapp_service.dart';
import '../widgets/jcoco_visuels.dart';

const Color _waveBleu = Color(0xFF1DC3F0);
const Color _orangeMoney = Color(0xFFFF7900);

/// Affiche l'écran d'encaissement Wave, Orange Money ou Moov Money.
///
/// Retourne la référence de la transaction, une chaîne vide si le paiement est
/// validé « à vérifier », ou `null` s'il est annulé.
Future<String?> showPaiementMobileSheet(
  BuildContext context, {
  required String mode, // 'wave', 'orange' ou 'moov'
  required int montant,
  String telClient = '',
  bool dejaVendu = false, // on complète la référence d'une vente déjà faite
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => _PaiementMobileSheet(mode: mode, montant: montant, telClient: telClient, dejaVendu: dejaVendu),
  );
}

class _PaiementMobileSheet extends StatefulWidget {
  final String mode;
  final int montant;
  final String telClient;
  final bool dejaVendu;

  const _PaiementMobileSheet({required this.mode, required this.montant, required this.telClient, required this.dejaVendu});

  @override
  State<_PaiementMobileSheet> createState() => _PaiementMobileSheetState();
}

class _PaiementMobileSheetState extends State<_PaiementMobileSheet> {
  final _reference = TextEditingController();
  String? _erreur;
  String? _info;

  String get mode => widget.mode;
  int get montant => widget.montant;
  String get telClient => widget.telClient;
  bool get _estWave => mode == 'wave';
  String get _nom => libellesModesPaiement[mode] ?? mode;
  Color get _couleur => switch (mode) { 'wave' => _waveBleu, 'orange' => _orangeMoney, _ => AppColors.primary };
  String get _titre => 'Paiement $_nom';
  String get _compte => PaiementConfig.compte(mode);

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  Future<void> _collerSms() async {
    final texte = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
    if (!mounted) return;
    final sms = PaiementMobileService.lireSms(texte);
    setState(() {
      _info = null;
      _erreur = null;
      if (texte.trim().isEmpty) {
        _erreur = 'Rien à coller. Copiez d’abord le SMS de $_nom.';
      } else if (sms.montants.isNotEmpty && !sms.montants.contains(montant)) {
        _erreur = 'Ce SMS parle de ${montantFcfa(sms.montants.first)}, pas de ${montantFcfa(montant)}. Vérifiez le paiement.';
      } else if (sms.reference == null) {
        _erreur = 'Référence introuvable dans ce texte. Tapez-la à la main.';
      } else {
        _reference.text = sms.reference!;
        _info = sms.montants.isEmpty ? 'Référence trouvée. Le montant n’est pas dans le SMS : vérifiez-le.' : 'Référence trouvée, montant conforme.';
      }
    });
  }

  void _valider() {
    final ref = PaiementMobileService.nettoyerReference(_reference.text);
    final deja = ref == null ? null : AppState.instance.recuAvecReference(ref);
    if (ref == null || deja != null) {
      setState(() {
        _info = null;
        _erreur = ref == null ? 'Recopiez la référence écrite dans le SMS de confirmation.' : 'Cette référence a déjà servi pour le reçu $deja.';
      });
      return;
    }
    Navigator.pop(context, ref);
  }

  Future<void> _validerSansReference() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Valider sans référence ?'),
        content: const Text('Le reçu portera la mention « Paiement à vérifier ». Vous pourrez ajouter la référence plus tard, depuis le reçu.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Revenir')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Valider sans référence')),
        ],
      ),
    );
    if (ok == true && mounted) Navigator.pop(context, '');
  }

  Future<void> _modifierCompte() async {
    final ctrl = TextEditingController(text: _compte);
    String? erreur;
    final valeur = await showDialog<String>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, maj) => AlertDialog(
          title: Text('Compte $_nom de l’atelier', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.primary)),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: _estWave ? TextInputType.url : TextInputType.phone,
            decoration: InputDecoration(
              labelText: _estWave ? 'Lien de paiement Wave Business' : 'Numéro $_nom',
              helperText: _estWave ? 'Collez le lien entier, il contient « M_ »' : '10 chiffres',
              errorText: erreur,
              errorMaxLines: 2,
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: const Text('Annuler')),
            TextButton(
              onPressed: () {
                final v = PaiementConfig.nettoyer(mode, ctrl.text);
                if (v == null) {
                  maj(() => erreur = _estWave ? 'Lien sans identifiant « M_… »' : 'Entrez un numéro à 10 chiffres');
                } else {
                  Navigator.pop(d, v);
                }
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
    if (valeur == null) return;
    AppState.instance.definirComptePaiement(mode, valeur);
    if (mounted) setState(() {});
  }

  void _snack(BuildContext context, String texte) {
    afficherNotification(context, texte, erreur: true);
  }

  Future<void> _envoyerParWhatsApp(BuildContext context) async {
    final message = switch (mode) {
      'wave' => PaiementMobileService.messageWave(montant),
      'orange' => PaiementMobileService.messageOrangeMoney(montant),
      _ => PaiementMobileService.messageMoov(montant),
    };
    final ok = await WhatsAppService.ouvrirConversation(telClient, message: message);
    if (!ok && context.mounted) _snack(context, "Impossible d'ouvrir WhatsApp.");
  }

  @override
  Widget build(BuildContext context) {
    final clientValide = _compte.isNotEmpty && !widget.dejaVendu && WhatsAppService.estValide(telClient);

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: _couleur,
                  child: Icon(_estWave ? Icons.waves : mode == 'moov' ? Icons.wifi : Icons.phone_iphone, color: Colors.white, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(_titre, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.primary)),
                ),
                IconButton(tooltip: 'Annuler le paiement', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: _couleur.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  const Text('MONTANT À ENCAISSER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8, color: AppColors.onSurfaceVariant)),
                  const SizedBox(height: 4),
                  Text(montantFcfa(montant), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.primary)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (!widget.dejaVendu) ...[
              if (_compte.isEmpty)
                _compteManquant()
              else ...[
                if (_estWave) ..._contenuWave(context) else if (mode == 'orange') ..._contenuOrange(context) else _contenuMoov(),
                TextButton(
                  onPressed: _modifierCompte,
                  child: Text('Changer le compte $_nom', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                ),
              ],
            ],
            const SizedBox(height: 12),
            if (clientValide)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: BorderSide(color: _couleur, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => _envoyerParWhatsApp(context),
                icon: Icon(Icons.chat, size: 16, color: _couleur),
                label: Text('Envoyer au client par WhatsApp', style: TextStyle(fontWeight: FontWeight.bold, color: _couleur)),
              ),
            const SizedBox(height: 16),
            const Text('Preuve du paiement', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primary)),
            const SizedBox(height: 4),
            Text(
              'Attendez le SMS de $_nom sur le téléphone de l’atelier, puis recopiez sa référence. Ne vous fiez pas à une capture montrée par le client.',
              style: const TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _reference,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              onChanged: (_) {
                if (_erreur != null || _info != null) setState(() => _erreur = _info = null);
              },
              decoration: InputDecoration(
                labelText: 'Référence de la transaction',
                errorText: _erreur,
                errorMaxLines: 3,
                helperText: _info,
                helperMaxLines: 2,
                helperStyle: const TextStyle(color: Color(0xFF047857), fontWeight: FontWeight.w700),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _collerSms,
                icon: const Icon(Icons.content_paste, size: 18),
                label: const Text('Coller le SMS de confirmation'),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.emeraldSuccess,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _valider,
                icon: const Icon(Icons.verified, size: 18),
                label: const Text('PAIEMENT REÇU', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            ),
            if (!widget.dejaVendu)
              TextButton(
                onPressed: _validerSansReference,
                child: const Text('Je n’ai pas encore la référence', style: TextStyle(color: AppColors.onSurfaceVariant)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _compteManquant() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.errorContainer, borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Le compte $_nom de l’atelier n’est pas renseigné.', style: const TextStyle(fontSize: 13, color: AppColors.onErrorContainer)),
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: AppColors.onErrorContainer),
              onPressed: _modifierCompte,
              child: const Text('Renseigner le compte', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      );

  Widget _contenuMoov() => Text(
        'Le client envoie ${montantFcfa(montant)} depuis son menu Moov Money au ${PaiementConfig.moovNumero}.',
        style: const TextStyle(fontSize: 13, color: AppColors.onSurface),
      );

  List<Widget> _contenuWave(BuildContext context) {
    final lien = PaiementMobileService.lienWave(montant).toString();
    return [
      const Text('Le client scanne ce QR code avec son application Wave :',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
      const SizedBox(height: 10),
      Center(
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _waveBleu, width: 2),
          ),
          child: QrImageView(data: lien, size: 190, backgroundColor: Colors.white),
        ),
      ),
      const SizedBox(height: 10),
      TextButton.icon(
        onPressed: () async {
          final ok = await PaiementMobileService.ouvrirWave(montant);
          if (!ok && context.mounted) _snack(context, "Impossible d'ouvrir le lien Wave.");
        },
        icon: const Icon(Icons.open_in_new, size: 16, color: _waveBleu),
        label: const Text('Ouvrir le lien Wave', style: TextStyle(color: _waveBleu, fontWeight: FontWeight.bold)),
      ),
    ];
  }

  List<Widget> _contenuOrange(BuildContext context) {
    Widget etape(String n, String texte) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              CircleAvatar(radius: 11, backgroundColor: _orangeMoney, child: Text(n, style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold))),
              const SizedBox(width: 10),
              Expanded(child: Text(texte, style: const TextStyle(fontSize: 12, color: AppColors.onSurface))),
            ],
          ),
        );

    return [
      const Text('Le client paie depuis son téléphone :', style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
      const SizedBox(height: 6),
      etape('1', 'Composer ${PaiementConfig.orangeMoneyUssd}'),
      etape('2', 'Choisir « Transfert d\'argent »'),
      etape('3', 'Numéro : ${PaiementConfig.orangeMoneyNumero}'),
      etape('4', 'Montant : ${montantFcfa(montant)}, puis code secret'),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: PaiementConfig.orangeMoneyNumero));
                if (context.mounted) afficherNotification(context, 'Numéro Orange Money copié');
              },
              icon: const Icon(Icons.copy, size: 16, color: _orangeMoney),
              label: const Text('Copier le n°', style: TextStyle(color: _orangeMoney, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () async {
                final ok = await PaiementMobileService.composerOrangeMoney();
                if (!ok && context.mounted) _snack(context, 'Impossible d\'ouvrir le composeur.');
              },
              icon: const Icon(Icons.dialpad, size: 16, color: _orangeMoney),
              label: Text('Composer ${PaiementConfig.orangeMoneyUssd}', style: const TextStyle(color: _orangeMoney, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    ];
  }
}
