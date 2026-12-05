// Ouverture de la base locale selon la plateforme :
// - téléphone : SQLite natif ; ordinateur : SQLite via FFI ; navigateur : indisponible.
export 'ouverture_depot_web.dart' if (dart.library.io) 'ouverture_depot_io.dart';
