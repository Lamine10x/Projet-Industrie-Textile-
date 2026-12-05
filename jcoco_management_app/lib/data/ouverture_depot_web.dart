import 'depot_atelier.dart';

/// Navigateur : pas de base SQLite, l'appli tourne avec les données de démonstration.
Future<DepotAtelier> ouvrirDepotLocal() async =>
    throw UnsupportedError('Base locale indisponible dans le navigateur');
