import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

/// Connexion rapide par empreinte digitale (ou visage selon le téléphone).
class BiometrieService {
  BiometrieService._();
  static final LocalAuthentication _auth = LocalAuthentication();

  /// Vrai si le téléphone a un capteur ET au moins une empreinte enregistrée.
  static Future<bool> disponible() async {
    if (kIsWeb) return false;
    try {
      if (!await _auth.isDeviceSupported()) return false;
      if (!await _auth.canCheckBiometrics) return false;
      final inscrites = await _auth.getAvailableBiometrics();
      return inscrites.isNotEmpty;
    } catch (e) {
      debugPrint('Biométrie indisponible : $e');
      return false;
    }
  }

  /// Affiche la fenêtre système d'empreinte. Retourne vrai si reconnue.
  static Future<bool> authentifier({String raison = 'Posez votre doigt pour ouvrir l’atelier J.COCO'}) async {
    try {
      return await _auth.authenticate(
        localizedReason: raison,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
        authMessages: const [
          AndroidAuthMessages(
            signInTitle: 'Connexion J.COCO',
            signInHint: 'Touchez le capteur d’empreinte',
            cancelButton: 'Utiliser le code PIN',
          ),
        ],
      );
    } catch (e) {
      debugPrint('Échec biométrie : $e');
      return false;
    }
  }
}
