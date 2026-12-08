import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../services/app_state.dart';
import '../widgets/jcoco_visuels.dart';
import 'tutoriels.dart';

/// Liste des tutoriels : un par fonctionnalité, rejouables à tout moment.
/// Retourne le tutoriel choisi (la visite est lancée par l'écran principal).
class TutorielsScreen extends StatelessWidget {
  const TutorielsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vus = AppState.instance.tutosVus;
    final faits = tousLesTutoriels.where((t) => vus.contains(t.id)).length;
    final total = tousLesTutoriels.length;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.primary,
        title: const Text('Tutoriels', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF1A2B4C), Color(0xFF031636)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(children: [
                  Icon(Icons.school_outlined, color: AppColors.secondaryFixed, size: 20),
                  SizedBox(width: 8),
                  Text('Apprendre en quelques minutes', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                ]),
                const SizedBox(height: 6),
                const Text(
                  'Chaque tutoriel vous montre directement sur l’écran où toucher. Vous pouvez les revoir quand vous voulez.',
                  style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: faits / total,
                    minHeight: 6,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation(AppColors.secondaryContainer),
                  ),
                ),
                const SizedBox(height: 6),
                Text('$faits sur $total tutoriels suivis', style: const TextStyle(color: Colors.white70, fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...tousLesTutoriels.asMap().entries.map((e) {
            final t = e.value;
            final vu = vus.contains(t.id);
            final n = t.etapes().length;
            return ApparitionDecalee(
              index: e.key,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: PressionAnimee(
                  onTap: () => Navigator.pop(context, t),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE6E3DD)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(color: t.couleur.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(13)),
                          child: Icon(t.icone, color: t.couleur, size: 23),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.titre, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.primary)),
                              const SizedBox(height: 2),
                              Text('${t.resume} · $n étapes', style: const TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        vu
                            ? const Column(mainAxisSize: MainAxisSize.min, children: [
                                Icon(Icons.check_circle, color: AppColors.emeraldSuccess, size: 22),
                                Text('Revoir', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.emeraldSuccess)),
                              ])
                            : const Icon(Icons.play_circle_fill, color: AppColors.secondary, size: 30),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
