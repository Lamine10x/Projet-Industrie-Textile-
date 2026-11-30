/// Identifiants marchands de J.COCO pour les paiements mobile money.
///
/// Aucune clé secrète ici : seuls des identifiants publics, que le client
/// voit de toute façon au moment de payer.
class PaiementConfig {
  PaiementConfig._();

  /// Identifiant marchand Wave (commence par « M_ »).
  /// À récupérer dans l'application Wave Business : Paramètres > Lien de paiement.
  /// Le lien a la forme `https://pay.wave.com/m/ID/c/ci/`
  static const String waveMerchantId = 'M_ci_A_REMPLACER';

  /// Numéro Orange Money marchand de l'atelier (affiché au client).
  static const String orangeMoneyNumero = '07 88 44 22 10';

  /// Nom affiché comme bénéficiaire.
  static const String nomMarchand = 'J.COCO Atelier Batik';

  /// Code USSD du menu Orange Money Côte d'Ivoire.
  static const String orangeMoneyUssd = '#144#';

  /// Indique si l'identifiant Wave a été renseigné.
  static bool get waveConfigure => !waveMerchantId.contains('A_REMPLACER');
}
