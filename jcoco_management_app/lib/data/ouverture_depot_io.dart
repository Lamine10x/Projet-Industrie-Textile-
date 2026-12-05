import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'base_locale.dart';
import 'depot_atelier.dart';

/// Sur téléphone : SQLite d'Android / iOS. Sur ordinateur : SQLite via FFI,
/// base rangée dans le dossier de données de l'application.
Future<DepotAtelier> ouvrirDepotLocal() async {
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    final dossier = await getApplicationSupportDirectory();
    return DepotAtelier.ouvrir(fabrique: databaseFactoryFfi, chemin: p.join(dossier.path, BaseLocale.nomFichier));
  }
  return DepotAtelier.ouvrir();
}
