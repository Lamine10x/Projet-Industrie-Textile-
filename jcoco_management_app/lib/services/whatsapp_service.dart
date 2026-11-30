import 'package:url_launcher/url_launcher.dart';

/// Ouverture de conversations WhatsApp (application mobile) à partir
/// du numéro d'un client ou d'un partenaire.
class WhatsAppService {
  WhatsAppService._();

  /// Indicatif de la Côte d'Ivoire, appliqué aux numéros locaux.
  static const String indicatifPays = '225';

  /// Normalise un numéro saisi librement au format international
  /// attendu par WhatsApp (chiffres uniquement, sans « + »).
  ///
  /// Exemples acceptés :
  /// - `07 88 44 22 10`      -> `2250788442210`
  /// - `+225 07 88 44 22 10` -> `2250788442210`
  /// - `00225 0788442210`    -> `2250788442210`
  ///
  /// Retourne `null` si le numéro est invalide.
  static String? normaliserNumero(String saisie) {
    var chiffres = saisie.replaceAll(RegExp(r'[^0-9]'), '');
    if (chiffres.startsWith('00')) {
      chiffres = chiffres.substring(2);
    }
    // Numéro local ivoirien (10 chiffres depuis 2021)
    if (chiffres.length == 10) {
      chiffres = '$indicatifPays$chiffres';
    }
    // Format international : entre 11 et 15 chiffres (norme E.164)
    if (chiffres.length < 11 || chiffres.length > 15) {
      return null;
    }
    return chiffres;
  }

  /// Indique si le numéro saisi est exploitable par WhatsApp.
  static bool estValide(String saisie) => normaliserNumero(saisie) != null;

  /// Ouvre WhatsApp sur la conversation du [numero] avec un [message]
  /// pré-rempli (optionnel).
  ///
  /// Retourne `false` si le numéro est invalide ou si aucune application
  /// ne peut ouvrir le lien.
  static Future<bool> ouvrirConversation(String numero, {String message = ''}) async {
    final numeroNormalise = normaliserNumero(numero);
    if (numeroNormalise == null) return false;

    final texte = Uri.encodeComponent(message);

    // 1) Schéma natif : ouvre directement l'application WhatsApp.
    final lienNatif = Uri.parse(
      'whatsapp://send?phone=$numeroNormalise${message.isEmpty ? '' : '&text=$texte'}',
    );
    try {
      if (await launchUrl(lienNatif, mode: LaunchMode.externalApplication)) {
        return true;
      }
    } catch (_) {
      // WhatsApp non installé : on passe au lien web.
    }

    // 2) Repli : lien universel wa.me (WhatsApp Business ou navigateur).
    final lienWeb = Uri.parse(
      'https://wa.me/$numeroNormalise${message.isEmpty ? '' : '?text=$texte'}',
    );
    try {
      return await launchUrl(lienWeb, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
