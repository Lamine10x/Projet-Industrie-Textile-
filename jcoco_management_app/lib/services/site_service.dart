import 'package:url_launcher/url_launcher.dart';

/// Site vitrine de l'atelier, ouvert dans le navigateur du téléphone.
class SiteService {
  SiteService._();

  /// Adresse publique du site (à remplacer par le nom de domaine quand il sera actif).
  static const String adresse = 'jcoco-batik.netlify.app';

  static Uri get lien => Uri.https(adresse);

  /// Retourne `false` si aucun navigateur ne peut ouvrir le site.
  static Future<bool> ouvrir() async {
    try {
      return await launchUrl(lien, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
