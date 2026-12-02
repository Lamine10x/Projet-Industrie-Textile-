import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Photos des pièces prises avec le téléphone, rangées dans le dossier privé
/// de l'appli (elles restent disponibles hors ligne).
class PhotosService {
  PhotosService._();
  static final ImagePicker _picker = ImagePicker();

  static Future<Directory> dossierPhotos() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory(p.join(base.path, 'photos'));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// Ouvre l'appareil photo ou la galerie ; retourne le chemin de la photo copiée.
  static Future<String?> choisir({required bool camera, required String idPiece}) async {
    try {
      final x = await _picker.pickImage(
        source: camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 82,
      );
      if (x == null) return null;
      final dossier = await dossierPhotos();
      final nom = '${idPiece.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final destination = p.join(dossier.path, nom);
      await File(x.path).copy(destination);
      return destination;
    } catch (e) {
      debugPrint('Photo impossible : $e');
      return null;
    }
  }

  /// Supprime une ancienne photo locale (jamais une image intégrée à l'appli).
  static Future<void> supprimer(String chemin) async {
    if (chemin.startsWith('assets/')) return;
    try {
      final f = File(chemin);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
