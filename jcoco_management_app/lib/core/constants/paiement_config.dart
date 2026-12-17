/// Comptes marchands de J.COCO pour les paiements mobile money.
///
/// Aucune clé secrète ici : seulement ce que le client voit au moment de payer.
/// Les comptes se renseignent dans l'appli, sur l'écran d'encaissement, et sont
/// gardés dans la base locale. Vides au départ : on n'envoie jamais un client
/// payer sur un numéro qui n'a pas été saisi par l'atelier.
class PaiementConfig {
  PaiementConfig._();

  /// Identifiant marchand Wave (commence par « M_ »), tiré du lien de paiement
  /// `https://pay.wave.com/m/ID/c/ci/` de Wave Business.
  static String waveMerchantId = '';
  static String orangeMoneyNumero = '';
  static String moovNumero = '';

  /// Nom affiché comme bénéficiaire.
  static const String nomMarchand = 'J.COCO Atelier Batik';

  /// Code USSD du menu Orange Money Côte d'Ivoire.
  static const String orangeMoneyUssd = '#144#';

  static String compte(String mode) => switch (mode) {
        'wave' => waveMerchantId,
        'orange' => orangeMoneyNumero,
        'moov' => moovNumero,
        _ => '',
      };

  static void definir(String mode, String valeur) {
    switch (mode) {
      case 'wave':
        waveMerchantId = valeur;
      case 'orange':
        orangeMoneyNumero = valeur;
      case 'moov':
        moovNumero = valeur;
    }
  }

  /// Vérifie une saisie (lien Wave complet accepté) ; null si elle est invalide.
  static String? nettoyer(String mode, String saisie) {
    if (mode == 'wave') return RegExp(r'M_[A-Za-z0-9_-]{4,}').firstMatch(saisie)?.group(0);
    var n = saisie.replaceAll(RegExp(r'\D'), '');
    if (n.startsWith('00225')) n = n.substring(5);
    if (n.length == 13 && n.startsWith('225')) n = n.substring(3);
    if (n.length != 10 || !n.startsWith('0')) return null;
    return [for (var i = 0; i < 10; i += 2) n.substring(i, i + 2)].join(' ');
  }
}
