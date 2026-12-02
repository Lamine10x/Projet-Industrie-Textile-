import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/constants/app_colors.dart';
import '../services/sauvegarde_service.dart';
import '../widgets/jcoco_visuels.dart';

/// Feuille « Sauvegarde & restauration » ouverte depuis le menu profil.
Future<void> ouvrirSauvegarde(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => const _FeuilleSauvegarde(),
  );
}

class _FeuilleSauvegarde extends StatefulWidget {
  const _FeuilleSauvegarde();

  @override
  State<_FeuilleSauvegarde> createState() => _FeuilleSauvegardeState();
}

class _FeuilleSauvegardeState extends State<_FeuilleSauvegarde> {
  DateTime? _derniere;
  bool _occupe = false;

  @override
  void initState() {
    super.initState();
    SauvegardeService.derniereSauvegarde().then((d) {
      if (mounted) setState(() => _derniere = d);
    });
  }

  Future<void> _exporter() async {
    setState(() => _occupe = true);
    try {
      await SauvegardeService.exporterEtPartager();
      final d = await SauvegardeService.derniereSauvegarde();
      if (mounted) setState(() => _derniere = d);
    } catch (e) {
      if (mounted) afficherNotification(context, 'Sauvegarde impossible : $e');
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  Future<void> _restaurer() async {
    final messager = ScaffoldMessenger.of(context);
    final navigateur = Navigator.of(context);
    String? contenu;
    ResumeSauvegarde resume;
    try {
      contenu = await SauvegardeService.choisirFichier();
      if (contenu == null) return;
      resume = SauvegardeService.lireResume(contenu);
    } on FormatException catch (e) {
      if (mounted) afficherNotification(context, e.message);
      return;
    } catch (e) {
      if (mounted) afficherNotification(context, 'Lecture du fichier impossible : $e');
      return;
    }
    if (!mounted) return;
    final quand = resume.date == null ? 'date inconnue' : DateFormat('d MMMM yyyy à HH:mm', 'fr_FR').format(resume.date!);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Remplacer les données ?', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.primary)),
        content: Text(
          'Sauvegarde du $quand :\n'
          '• ${resume.pieces} pièces · ${resume.matieres} matières\n'
          '• ${resume.ventes} ventes · ${resume.reservations} ateliers clients\n'
          '• ${resume.photos} photos\n\n'
          'Toutes les données actuelles de ce téléphone seront remplacées. Votre code PIN ne change pas.',
          style: const TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.secondary),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Restaurer'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _occupe = true);
    try {
      await SauvegardeService.restaurer(contenu);
      navigateur.pop();
      messager.showSnackBar(const SnackBar(content: Text('Données restaurées.')));
    } catch (e) {
      if (mounted) {
        setState(() => _occupe = false);
        afficherNotification(context, 'Restauration impossible : $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ancienne = _derniere == null || DateTime.now().difference(_derniere!).inDays >= 7;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 16),
            const Text('Sauvegarde & restauration', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.primary)),
            const SizedBox(height: 6),
            const Text(
              'Un seul fichier contient le catalogue, les photos, les stocks, les lots, les ateliers clients et les ventes. '
              'Envoyez-le sur WhatsApp ou Google Drive pour le garder à l’abri.',
              style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant, height: 1.4),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ancienne ? AppColors.errorContainer.withValues(alpha: 0.5) : AppColors.emeraldSuccess.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(children: [
                Icon(ancienne ? Icons.history : Icons.verified, size: 18, color: ancienne ? AppColors.error : AppColors.emeraldSuccess),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _derniere == null
                        ? 'Aucune sauvegarde faite depuis ce téléphone.'
                        : 'Dernière sauvegarde : ${DateFormat('d MMMM yyyy à HH:mm', 'fr_FR').format(_derniere!)}'
                            '${ancienne ? ' — pensez à en refaire une.' : ''}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: AppColors.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                onPressed: _occupe ? null : _exporter,
                icon: _occupe
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.ios_share),
                label: const Text('Sauvegarder et partager', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.secondary,
                  side: const BorderSide(color: AppColors.secondary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _occupe ? null : _restaurer,
                icon: const Icon(Icons.settings_backup_restore),
                label: const Text('Restaurer depuis un fichier', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
