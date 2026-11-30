/// Titres de civilité ignorés dans le calcul des initiales.
const _titres = {
  'maitre', 'maître', 'me', 'm', 'mr', 'monsieur', 'mme', 'madame',
  'mlle', 'mademoiselle', 'dr', 'docteur', 'pr', 'professeur',
};

/// Calcule les initiales (2 lettres max) d'un nom complet.
///
/// Les titres de civilité sont ignorés, puis on garde la première lettre
/// du premier et du dernier mot :
/// - `Maître Jean Kouadio` -> `JK`
/// - `Awa Diallo`          -> `AD`
/// - `Fatou`               -> `F`
/// - ``                    -> `?`
String initialesDe(String nomComplet) {
  final mots = nomComplet
      .trim()
      .split(RegExp(r'[\s\-]+'))
      .where((m) => m.isNotEmpty)
      .toList();

  final sansTitres = mots
      .where((m) => !_titres.contains(m.toLowerCase().replaceAll('.', '')))
      .toList();
  final retenus = sansTitres.isNotEmpty ? sansTitres : mots;

  if (retenus.isEmpty) return '?';
  if (retenus.length == 1) return retenus.first.characters1.toUpperCase();
  return '${retenus.first.characters1}${retenus.last.characters1}'.toUpperCase();
}

extension on String {
  /// Premier caractère (gère les lettres accentuées comme « É »).
  String get characters1 => isEmpty ? '' : String.fromCharCode(runes.first);
}
