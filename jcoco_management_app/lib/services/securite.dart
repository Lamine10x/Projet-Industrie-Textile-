import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

/// Outils de hachage : les secrets (PIN, mot de passe, réponse secrète)
/// ne sont jamais conservés en clair, seulement leur empreinte salée.
class Securite {
  Securite._();

  static const int iterations = 12000;

  /// Sel aléatoire (16 octets, encodé en base64).
  static String nouveauSel() {
    final r = Random.secure();
    return base64Encode(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  /// PBKDF2-HMAC-SHA256 (32 octets), encodé en base64.
  static String hacher(String secret, String sel, {int iterations = iterations}) {
    final hmac = Hmac(sha256, utf8.encode(secret));
    final saltBytes = base64Decode(sel);
    // Bloc unique (32 octets = taille d'une sortie SHA-256).
    final bloc = Uint8List(saltBytes.length + 4)
      ..setAll(0, saltBytes)
      ..setAll(saltBytes.length, [0, 0, 0, 1]);
    var u = hmac.convert(bloc).bytes;
    final resultat = Uint8List.fromList(u);
    for (var i = 1; i < iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < resultat.length; j++) {
        resultat[j] ^= u[j];
      }
    }
    return base64Encode(resultat);
  }

  /// Comparaison en temps constant (évite les attaques par chronométrage).
  static bool egaux(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// Normalise une réponse secrète : minuscules, sans accents, espaces réduits.
  /// « Liane de Bassam » et «  liane  de bassam » donnent le même résultat.
  static String normaliserReponse(String s) {
    const accents = {
      'à': 'a', 'â': 'a', 'ä': 'a', 'á': 'a', 'ã': 'a',
      'ç': 'c',
      'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
      'î': 'i', 'ï': 'i', 'í': 'i',
      'ô': 'o', 'ö': 'o', 'ó': 'o', 'õ': 'o',
      'ù': 'u', 'û': 'u', 'ü': 'u', 'ú': 'u',
      'ÿ': 'y', 'œ': 'oe', 'æ': 'ae', '’': "'",
    };
    final bas = s.toLowerCase().trim();
    final sb = StringBuffer();
    for (final c in bas.split('')) {
      sb.write(accents[c] ?? c);
    }
    return sb.toString().replaceAll(RegExp(r'\s+'), ' ');
  }
}
