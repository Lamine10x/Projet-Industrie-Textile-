import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import '../data/base_locale.dart';
import 'agenda_service.dart';
import 'app_state.dart';
import 'photos_service.dart';
import '../widgets/jcoco_visuels.dart' show AppImages;

/// Sauvegarde complète de l'atelier dans un seul fichier (.jcoco, du JSON) :
/// catalogue, matières, lots, ateliers clients, ventes et photos des pièces.
/// Le compte (PIN, mot de passe, question secrète) n'y figure jamais : il reste
/// dans le coffre sécurisé du téléphone.
class SauvegardeService {
  SauvegardeService._();

  static const format = 'jcoco-sauvegarde';
  static const tables = ['meta', 'pieces', 'matieres', 'lots', 'cuves', 'mouvements', 'reservations', 'ventes', 'lignes_vente'];
  static const _cleDerniere = 'derniere_sauvegarde';

  // ------------------------------------------------------------------ cœur (testable)

  /// Produit le contenu du fichier de sauvegarde.
  static Future<String> exporterJson(Database db, {Directory? dossierPhotos}) async {
    final donnees = <String, Object?>{};
    for (final t in tables) {
      donnees[t] = await db.query(t);
    }
    final photos = <String, String>{};
    for (final l in donnees['pieces'] as List<Map<String, Object?>>) {
      final chemin = l['image'] as String?;
      if (chemin == null || chemin.startsWith('assets/')) continue;
      final f = File(chemin);
      if (await f.exists()) photos[p.basename(chemin)] = base64Encode(await f.readAsBytes());
    }
    return jsonEncode({
      'format': format,
      'schema': BaseLocale.version,
      'date': DateTime.now().toIso8601String(),
      'tables': donnees,
      'photos': photos,
    });
  }

  /// Résumé lisible d'un fichier avant restauration (lève FormatException s'il est invalide).
  static ResumeSauvegarde lireResume(String contenu) {
    final j = _decoder(contenu);
    final t = j['tables'] as Map<String, dynamic>;
    int n(String k) => (t[k] as List?)?.length ?? 0;
    return ResumeSauvegarde(
      date: DateTime.tryParse(j['date'] as String? ?? ''),
      pieces: n('pieces'),
      matieres: n('matieres'),
      ventes: n('ventes'),
      reservations: n('reservations'),
      photos: (j['photos'] as Map?)?.length ?? 0,
    );
  }

  /// Remplace toutes les données par celles du fichier (en une seule transaction).
  static Future<void> restaurerJson(Database db, String contenu, {required Directory dossierPhotos}) async {
    final j = _decoder(contenu);
    final t = j['tables'] as Map<String, dynamic>;
    final photos = (j['photos'] as Map?)?.cast<String, String>() ?? const {};

    // Les photos sont réécrites dans le dossier de ce téléphone.
    final nouveauxChemins = <String, String>{};
    for (final e in photos.entries) {
      final dest = p.join(dossierPhotos.path, p.basename(e.key));
      await File(dest).writeAsBytes(base64Decode(e.value));
      nouveauxChemins[e.key] = dest;
    }

    await db.transaction((txn) async {
      for (final nom in tables.reversed) {
        // Fichier d'avant les cuves : on garde celles du téléphone.
        if (nom == 'cuves' && t['cuves'] == null) continue;
        await txn.delete(nom);
      }
      for (final nom in tables) {
        for (final brut in (t[nom] as List? ?? const [])) {
          final ligne = Map<String, Object?>.from(brut as Map);
          if (nom == 'pieces') {
            final img = ligne['image'] as String?;
            if (img != null && !img.startsWith('assets/')) {
              ligne['image'] = nouveauxChemins[p.basename(img)] ?? AppImages.pontonIndigoOcre;
            }
          }
          await txn.insert(nom, ligne, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
      if ((j['schema'] as int? ?? 0) < 3) await BaseLocale.conserverAnciensPrix(txn);
      await txn.insert('meta', {'cle': 'initialise', 'valeur': '1'}, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  static Map<String, dynamic> _decoder(String contenu) {
    final Object? j;
    try {
      j = jsonDecode(contenu);
    } catch (_) {
      throw const FormatException('Ce fichier n’est pas une sauvegarde J.COCO.');
    }
    if (j is! Map<String, dynamic> || j['format'] != format || j['tables'] is! Map) {
      throw const FormatException('Ce fichier n’est pas une sauvegarde J.COCO.');
    }
    if ((j['schema'] as int? ?? 0) > BaseLocale.version) {
      throw const FormatException('Sauvegarde faite avec une version plus récente de l’appli : mettez-la à jour.');
    }
    return j;
  }

  // ------------------------------------------------------------------ téléphone

  /// Crée le fichier et ouvre le partage (WhatsApp, Drive, Gmail…).
  static Future<void> exporterEtPartager() async {
    final depot = AppState.instance.depot;
    if (depot == null) throw StateError('Base locale indisponible');
    final contenu = await exporterJson(depot.db);
    final dossier = await getTemporaryDirectory();
    final nom = 'JCOCO_sauvegarde_${DateFormat('yyyy-MM-dd_HHmm').format(DateTime.now())}.jcoco';
    final f = File(p.join(dossier.path, nom));
    await f.writeAsString(contenu);
    await depot.ecrireMeta(_cleDerniere, DateTime.now().toIso8601String());
    await SharePlus.instance.share(ShareParams(
      files: [XFile(f.path, mimeType: 'application/json')],
      subject: 'Sauvegarde J.COCO Atelier Batik',
      text: 'Sauvegarde de l’atelier J.COCO du ${DateFormat('d MMMM yyyy à HH:mm', 'fr_FR').format(DateTime.now())}. '
          'À conserver : elle permet de tout retrouver sur un nouveau téléphone.',
    ));
  }

  static Future<DateTime?> derniereSauvegarde() async {
    final v = await AppState.instance.depot?.lireMeta(_cleDerniere);
    return v == null ? null : DateTime.tryParse(v);
  }

  /// Laisse choisir un fichier ; retourne son contenu (null si annulé).
  static Future<String?> choisirFichier() async {
    final f = await FilePicker.pickFile(type: FileType.any);
    if (f == null) return null;
    if (f.path != null) return File(f.path!).readAsString();
    return f.xFile.readAsString();
  }

  /// Restaure le contenu choisi puis recharge l'appli.
  static Future<void> restaurer(String contenu) async {
    final depot = AppState.instance.depot;
    if (depot == null) throw StateError('Base locale indisponible');
    await restaurerJson(depot.db, contenu, dossierPhotos: await PhotosService.dossierPhotos());
    AppState.instance.panier.clear();
    await AppState.instance.brancherDepot(depot);
    await AgendaService.instance.toutSynchroniser();
  }
}

class ResumeSauvegarde {
  final DateTime? date;
  final int pieces, matieres, ventes, reservations, photos;
  const ResumeSauvegarde({this.date, required this.pieces, required this.matieres, required this.ventes, required this.reservations, required this.photos});
}
