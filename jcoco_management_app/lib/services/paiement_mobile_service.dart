import 'package:url_launcher/url_launcher.dart';
import '../core/constants/paiement_config.dart';

/// Paiements Wave et Orange Money sans API : liens marchands et code USSD.
/// Sans compte API, la preuve du paiement est le SMS de confirmation reçu par l'atelier.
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

  static String messageMoov(int montantFCFA) =>
      'Bonjour, pour régler $montantFCFA FCFA à ${PaiementConfig.nomMarchand} par Moov Money :\n'
      'Numéro : ${PaiementConfig.moovNumero}\n'
      'Montant : $montantFCFA FCFA\n'
      'Merci de nous envoyer la capture du SMS de confirmation.';

  /// Nettoie une référence saisie ; null si elle ne ressemble pas à une référence.
  static String? nettoyerReference(String saisie) {
    final r = saisie.trim().replaceAll(RegExp(r'\s+'), '').replaceAll(RegExp(r'[.,;:]+$'), '').toUpperCase();
    return RegExp(r'^(?=.*\d)[A-Z0-9._-]{5,40}$').hasMatch(r) ? r : null;
  }

  /// Lit la référence et les montants d'un SMS de confirmation (le solde du compte est ignoré).
  static LectureSms lireSms(String sms) {
    final montants = <int>{};
    for (final m in RegExp(r'(\d{1,3}(?:[ .,\u00A0\u202F]\d{3})+|\d+)(?:[.,]\d{1,2})?[ \u00A0\u202F]*(?:FCFA|F ?CFA|CFA|XOF|F)\b', caseSensitive: false).allMatches(sms)) {
      final avant = sms.substring(m.start > 30 ? m.start - 30 : 0, m.start).toLowerCase();
      if (RegExp(r'(solde|frais)[^.\n]*$').hasMatch(avant)) continue;
      final v = int.tryParse(m.group(1)!.replaceAll(RegExp(r'\D'), ''));
      if (v != null) montants.add(v);
    }
    bool convient(String r) => RegExp(r'\d').hasMatch(r) && !RegExp(r'^(?:\+?225)?0\d{9}$').hasMatch(r);
    String? reference;
    final etiquettes = RegExp(
      r'(?:\bid\b|\br[ée]f(?:[ée]rence)?\b|\btransaction\b|\btxn\b)[\s.:#°]*(?:\b(?:id|n|no|est|de|la|transaction)\b[\s.:#°]*)*([A-Z0-9][A-Z0-9._-]{4,})',
      caseSensitive: false,
    );
    for (final m in etiquettes.allMatches(sms)) {
      final r = nettoyerReference(m.group(1)!);
      if (r != null && convient(r)) {
        reference = r;
        break;
      }
    }
    return LectureSms(reference, montants);
  }
}

class LectureSms {
  final String? reference;
  final Set<int> montants;
  const LectureSms(this.reference, this.montants);
}
