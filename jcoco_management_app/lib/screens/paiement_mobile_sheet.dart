import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/paiement_config.dart';
import '../services/paiement_mobile_service.dart';
import '../services/whatsapp_service.dart';
import '../widgets/jcoco_visuels.dart';

const Color _waveBleu = Color(0xFF1DC3F0);
const Color _orangeMoney = Color(0xFFFF7900);

/// Affiche l'écran d'encaissement Wave ou Orange Money.
/// Retourne `true` si le caissier confirme avoir reçu le paiement.
Future<bool> showPaiementMobileSheet(
  BuildContext context, {
  required String mode, // 'wave' ou 'orange'
  required int montant,
  String telClient = '',
}) async {
  final confirme = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => _PaiementMobileSheet(mode: mode, montant: montant, telClient: telClient),
  );
  return confirme ?? false;
}

class _PaiementMobileSheet extends StatelessWidget {
  final String mode;
  final int montant;
  final String telClient;

  const _PaiementMobileSheet({required this.mode, required this.montant, required this.telClient});

  bool get _estWave => mode == 'wave';
  Color get _couleur => _estWave ? _waveBleu : _orangeMoney;
  String get _titre => _estWave ? 'Paiement Wave' : 'Paiement Orange Money';

  void _snack(BuildContext context, String texte) {
    afficherNotification(context, texte, erreur: true);
  }

  Future<void> _envoyerParWhatsApp(BuildContext context) async {
    final message = _estWave
        ? PaiementMobileService.messageWave(montant)
        : PaiementMobileService.messageOrangeMoney(montant);
    final ok = await WhatsAppService.ouvrirConversation(telClient, message: message);
    if (!ok && context.mounted) _snack(context, "Impossible d'ouvrir WhatsApp.");
  }

  @override
  Widget build(BuildContext context) {
    final clientValide = WhatsAppService.estValide(telClient);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: _couleur,
                  child: Icon(_estWave ? Icons.waves : Icons.phone_iphone, color: Colors.white, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(_titre, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.primary)),
                ),
                IconButton(onPressed: () => Navigator.pop(context, false), icon: const Icon(Icons.close)),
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
                  Text('$montant FCFA', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.primary)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_estWave) ..._contenuWave(context) else ..._contenuOrange(context),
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
            const Text(
              'Vérifiez la réception du paiement (SMS ou application marchande) avant de valider.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.emeraldSuccess,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Navigator.pop(context, true),
                icon: const Icon(Icons.verified, size: 18),
                label: const Text('PAIEMENT REÇU', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _contenuWave(BuildContext context) {
    if (!PaiementConfig.waveConfigure) {
      return [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.errorContainer, borderRadius: BorderRadius.circular(12)),
          child: const Text(
            "Identifiant marchand Wave non configuré.\nRenseignez-le dans lib/core/constants/paiement_config.dart.",
            style: TextStyle(fontSize: 12, color: AppColors.onErrorContainer),
          ),
        ),
      ];
    }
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
      etape('4', 'Montant : $montant FCFA, puis code secret'),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(const ClipboardData(text: PaiementConfig.orangeMoneyNumero));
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
