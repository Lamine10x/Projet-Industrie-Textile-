import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'securite.dart';

/// Accès au coffre sécurisé du téléphone (Android Keystore / iOS Keychain).
/// Abstrait pour pouvoir tester sans téléphone.
abstract class CoffreSecurise {
  Future<String?> lire(String cle);
  Future<void> ecrire(String cle, String valeur);
  Future<void> supprimer(String cle);
}

class CoffreTelephone implements CoffreSecurise {
  static const _stockage = FlutterSecureStorage(aOptions: AndroidOptions());
  @override
  Future<String?> lire(String cle) => _stockage.read(key: cle);
  @override
  Future<void> ecrire(String cle, String valeur) => _stockage.write(key: cle, value: valeur);
  @override
  Future<void> supprimer(String cle) => _stockage.delete(key: cle);
}

/// Coffre en mémoire, pour les tests.
class CoffreMemoire implements CoffreSecurise {
  final Map<String, String> donnees = {};
  @override
  Future<String?> lire(String cle) async => donnees[cle];
  @override
  Future<void> ecrire(String cle, String valeur) async => donnees[cle] = valeur;
  @override
  Future<void> supprimer(String cle) async => donnees.remove(cle);
}

/// Informations publiques du compte (aucun secret).
class InfosCompte {
  final String nom;
  final String telephone;
  final String question;
  final bool biometrieActivee;
  const InfosCompte({required this.nom, required this.telephone, required this.question, required this.biometrieActivee});
}

/// Résultat d'une vérification (PIN, mot de passe ou réponse secrète).
class ResultatVerification {
  final bool succes;
  final int essaisRestants;
  final Duration? bloqueEncore;
  const ResultatVerification({required this.succes, this.essaisRestants = 0, this.bloqueEncore});

  bool get estBloque => bloqueEncore != null;
}

/// Compte du gérant : inscription, vérification des secrets, récupération,
/// blocage temporaire après trop d'échecs.
class CompteService {
  final CoffreSecurise coffre;
  final DateTime Function() maintenant;

  CompteService({CoffreSecurise? coffre, DateTime Function()? maintenant})
      : coffre = coffre ?? CoffreTelephone(),
        maintenant = maintenant ?? DateTime.now;

  static const int essaisMax = 5;
  static const Duration dureeBlocage = Duration(minutes: 1);

  static const _kNom = 'compte.nom';
  static const _kTel = 'compte.telephone';
  static const _kQuestion = 'compte.question';
  static const _kSel = 'compte.sel';
  static const _kPin = 'compte.hash_pin';
  static const _kMdp = 'compte.hash_mdp';
  static const _kReponse = 'compte.hash_reponse';
  static const _kBio = 'compte.biometrie';
  static const _kEchecs = 'compte.echecs';
  static const _kBlocage = 'compte.blocage_jusqua';

  Future<bool> existe() async => (await coffre.lire(_kPin)) != null;

  Future<InfosCompte?> infos() async {
    if (!await existe()) return null;
    return InfosCompte(
      nom: await coffre.lire(_kNom) ?? 'Gérant',
      telephone: await coffre.lire(_kTel) ?? '',
      question: await coffre.lire(_kQuestion) ?? '',
      biometrieActivee: (await coffre.lire(_kBio)) == '1',
    );
  }

  Future<void> inscrire({
    required String nom,
    required String telephone,
    required String motDePasse,
    required String pin,
    required String question,
    required String reponse,
  }) async {
    final sel = Securite.nouveauSel();
    await coffre.ecrire(_kSel, sel);
    await coffre.ecrire(_kNom, nom.trim());
    await coffre.ecrire(_kTel, telephone.trim());
    await coffre.ecrire(_kQuestion, question);
    await coffre.ecrire(_kPin, Securite.hacher('pin:$pin', sel));
    await coffre.ecrire(_kMdp, Securite.hacher('mdp:$motDePasse', sel));
    await coffre.ecrire(_kReponse, Securite.hacher('rep:${Securite.normaliserReponse(reponse)}', sel));
    await coffre.ecrire(_kBio, '0');
    await _remettreAZero();
  }

  Future<ResultatVerification> verifierPin(String pin) => _verifier(_kPin, 'pin:$pin');
  Future<ResultatVerification> verifierMotDePasse(String mdp) => _verifier(_kMdp, 'mdp:$mdp');
  Future<ResultatVerification> verifierReponse(String reponse) =>
      _verifier(_kReponse, 'rep:${Securite.normaliserReponse(reponse)}');

  /// Change le PIN et/ou le mot de passe (après une vérification réussie).
  Future<void> reinitialiser({String? nouveauPin, String? nouveauMotDePasse}) async {
    final sel = await coffre.lire(_kSel);
    if (sel == null) return;
    if (nouveauPin != null) await coffre.ecrire(_kPin, Securite.hacher('pin:$nouveauPin', sel));
    if (nouveauMotDePasse != null) await coffre.ecrire(_kMdp, Securite.hacher('mdp:$nouveauMotDePasse', sel));
    await _remettreAZero();
  }

  Future<void> definirBiometrie(bool active) => coffre.ecrire(_kBio, active ? '1' : '0');

  /// Supprime entièrement le compte (réinitialisation de l'appareil).
  Future<void> supprimer() async {
    for (final k in [_kNom, _kTel, _kQuestion, _kSel, _kPin, _kMdp, _kReponse, _kBio, _kEchecs, _kBlocage]) {
      await coffre.supprimer(k);
    }
  }

  Future<Duration?> tempsDeBlocage() async {
    final jusqua = DateTime.tryParse(await coffre.lire(_kBlocage) ?? '');
    if (jusqua == null) return null;
    final reste = jusqua.difference(maintenant());
    return reste.isNegative ? null : reste;
  }

  Future<ResultatVerification> _verifier(String cleHash, String secret) async {
    final bloque = await tempsDeBlocage();
    if (bloque != null) return ResultatVerification(succes: false, bloqueEncore: bloque);

    final sel = await coffre.lire(_kSel);
    final attendu = await coffre.lire(cleHash);
    if (sel == null || attendu == null) return const ResultatVerification(succes: false);

    if (Securite.egaux(Securite.hacher(secret, sel), attendu)) {
      await _remettreAZero();
      return const ResultatVerification(succes: true, essaisRestants: essaisMax);
    }

    final echecs = int.parse(await coffre.lire(_kEchecs) ?? '0') + 1;
    if (echecs >= essaisMax) {
      await coffre.ecrire(_kBlocage, maintenant().add(dureeBlocage).toIso8601String());
      await coffre.ecrire(_kEchecs, '0');
      return const ResultatVerification(succes: false, bloqueEncore: dureeBlocage);
    }
    await coffre.ecrire(_kEchecs, '$echecs');
    return ResultatVerification(succes: false, essaisRestants: essaisMax - echecs);
  }

  Future<void> _remettreAZero() async {
    await coffre.ecrire(_kEchecs, '0');
    await coffre.supprimer(_kBlocage);
  }
}
