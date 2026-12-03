import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:jcoco_management_app/data/depot_atelier.dart';
import 'package:jcoco_management_app/services/app_state.dart';
import 'package:jcoco_management_app/tutoriels/tutoriels.dart';

void main() {
  sqfliteFfiInit();

  test('un tutoriel par fonctionnalité, identifiants uniques, étapes rédigées', () {
    final ids = tousLesTutoriels.map((t) => t.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final t in tousLesTutoriels) {
      final etapes = t.etapes();
      expect(etapes, isNotEmpty, reason: t.id);
      for (final e in etapes) {
        expect(e.titre.trim(), isNotEmpty);
        expect(e.texte.trim(), isNotEmpty);
      }
    }
  });

  test('les tutoriels suivis sont mémorisés après redémarrage', () async {
    final depot = await DepotAtelier.ouvrir(fabrique: databaseFactoryFfi, chemin: inMemoryDatabasePath);
    final etat = AppState();
    await etat.brancherDepot(depot);
    expect(etat.tutosVus, isEmpty);
    etat.marquerTutoVu('caisse');
    etat.marquerTutoVu('vitrine');
    etat.marquerTutoVu('caisse');
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final relu = AppState();
    await relu.brancherDepot(depot);
    expect(relu.tutosVus, {'caisse', 'vitrine'});
    await depot.fermer();
  });
}
