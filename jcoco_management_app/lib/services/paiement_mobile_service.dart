import 'package:url_launcher/url_launcher.dart';
import '../core/constants/paiement_config.dart';

/// Paiements Wave et Orange Money sans API : liens marchands et code USSD.
/// Le caissier confirme lui-même la réception du paiement.
class PaiementMobileService {
  PaiementMobileService._();

  /// Lien de paiement marchand Wave avec le montant pré-rempli (en FCFA).
  static Uri lienWave(int montantFCFA) {
    return Uri.parse('https://pay.wave.com/m/${PaiementConfig.waveMerchantId}/c/ci/')
        .replace(queryParameters: {'amount': '$montantFCFA'});
  }

  /// Ouvre le lien Wave (application Wave si installée, sinon navigateur).
  static Future<bool> ouvrirWave(int montantFCFA) async {
    try {
      return await launchUrl(lienWave(montantFCFA), mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Ouvre le composeur téléphonique avec le code USSD Orange Money.
  static Future<bool> composerOrangeMoney() async {
    // Le « # » doit être encodé (%23) dans un lien tel:
    final uri = Uri(scheme: 'tel', path: PaiementConfig.orangeMoneyUssd);
    try {
      // Ouvert dans une tâche séparée pour pouvoir revenir à l'appli sans la recharger.
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Message à envoyer au client par WhatsApp pour qu'il paie depuis son téléphone.
  static String messageWave(int montantFCFA) =>
      'Bonjour, voici le lien de paiement Wave de ${PaiementConfig.nomMarchand} '
      'pour un montant de $montantFCFA FCFA :\n${lienWave(montantFCFA)}';

  static String messageOrangeMoney(int montantFCFA) =>
      'Bonjour, pour régler $montantFCFA FCFA à ${PaiementConfig.nomMarchand} par Orange Money :\n'
      '1. Composez ${PaiementConfig.orangeMoneyUssd}\n'
      '2. Choisissez « Transfert d\'argent »\n'
      '3. Numéro : ${PaiementConfig.orangeMoneyNumero}\n'
      '4. Montant : $montantFCFA FCFA\n'
      'Merci de nous envoyer la capture du SMS de confirmation.';
}
