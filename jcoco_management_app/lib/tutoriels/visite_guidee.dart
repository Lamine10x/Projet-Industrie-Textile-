import 'dart:async';

import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';

/// Une étape de visite : un élément mis en lumière (ou une bulle centrée si
/// [cible] est nul) et une explication.
class EtapeVisite {
  final GlobalKey? cible;
  final String titre;
  final String texte;
  final IconData icone;

  /// Prépare l'écran avant l'étape (changer d'onglet, de sous-onglet…).
  final void Function()? preparer;

  const EtapeVisite({this.cible, required this.titre, required this.texte, this.icone = Icons.lightbulb_outline, this.preparer});
}

/// Lance une visite guidée par-dessus l'écran courant. Se termine quand
/// l'utilisateur arrive au bout (retourne true) ou quitte (false).
Future<bool> lancerVisite(BuildContext context, List<EtapeVisite> etapes) {
  final overlay = Overlay.of(context, rootOverlay: true);
  final resultat = Completer<bool>();
  late OverlayEntry entree;
  entree = OverlayEntry(
    builder: (_) => _CoucheVisite(
      etapes: etapes,
      onFin: (ok) {
        entree.remove();
        if (!resultat.isCompleted) resultat.complete(ok);
      },
    ),
  );
  overlay.insert(entree);
  return resultat.future;
}

class _CoucheVisite extends StatefulWidget {
  final List<EtapeVisite> etapes;
  final void Function(bool termine) onFin;
  const _CoucheVisite({required this.etapes, required this.onFin});

  @override
  State<_CoucheVisite> createState() => _CoucheVisiteState();
}

class _CoucheVisiteState extends State<_CoucheVisite> with SingleTickerProviderStateMixin {
  int _i = 0;
  Rect? _trou;
  bool _pret = false;
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    // Démarre après la première image : changer d'onglet pendant la
    // construction de la couche serait ignoré.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _aller(0);
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _aller(int i) async {
    setState(() {
      _i = i;
      _pret = false;
    });
    final e = widget.etapes[i];
    e.preparer?.call();
    await Future<void>.delayed(Duration(milliseconds: e.preparer != null ? 450 : 120));
    Rect? r;
    final ctx = e.cible?.currentContext;
    if (ctx != null && ctx.mounted) {
      await Scrollable.ensureVisible(ctx, alignment: 0.1, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      if (!ctx.mounted || !mounted) return;
      final box = ctx.findRenderObject() as RenderBox?;
      if (box != null && box.hasSize && box.attached) {
        final o = box.localToGlobal(Offset.zero);
        final ecran = MediaQuery.of(context).size;
        r = (o & box.size).inflate(6).intersect(Offset.zero & ecran);
        // Un grand élément passé en partie sous l'en-tête : on ne met en
        // lumière que sa partie visible, sous l'en-tête.
        final basEntete = MediaQuery.of(context).padding.top + 76;
        if (r.top < basEntete && r.bottom > basEntete + 120) {
          r = Rect.fromLTRB(r.left, basEntete, r.right, r.bottom);
        }
        // Une zone très haute est réduite à son début pour laisser la place à la bulle.
        final hMax = ecran.height * 0.42;
        if (r.height > hMax) r = Rect.fromLTWH(r.left, r.top, r.width, hMax);
        if (r.isEmpty) r = null;
      }
    }
    if (!mounted) return;
    setState(() {
      _trou = r;
      _pret = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.etapes[_i];
    final n = widget.etapes.length;
    final ecran = MediaQuery.of(context).size;
    final pad = MediaQuery.of(context).padding;
    final trou = _trou;
    final enBas = trou == null ? null : trou.center.dy < ecran.height * 0.5;

    final bulle = Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFFFDBCF), width: 1.5),
          boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 24, offset: Offset(0, 8))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: AppColors.secondary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                  child: Icon(e.icone, color: AppColors.secondary, size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(e.titre, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.primary))),
                Text('${_i + 1}/$n', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 8),
            Text(e.texte, style: const TextStyle(fontSize: 14.5, height: 1.45, color: Color(0xFF2B2E35))),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: (_i + 1) / n,
                minHeight: 4,
                backgroundColor: const Color(0xFFEDE7E1),
                valueColor: const AlwaysStoppedAnimation(AppColors.secondary),
              ),
            ),
            Row(
              children: [
                TextButton(
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                  onPressed: () => widget.onFin(false),
                  child: const Text('Quitter', style: TextStyle(color: AppColors.onSurfaceVariant, fontWeight: FontWeight.w700)),
                ),
                const Spacer(),
                if (_i > 0)
                  TextButton(
                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                    onPressed: () => _aller(_i - 1),
                    child: const Text('Précédent', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                  ),
                const SizedBox(width: 4),
                FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: AppColors.secondary, padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  onPressed: _i == n - 1 ? () => widget.onFin(true) : () => _aller(_i + 1),
                  child: Text(_i == n - 1 ? 'Terminer' : 'Suivant', style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return Stack(
      children: [
        // Voile sombre percé autour de l'élément expliqué (bloque les touches).
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, _) => TweenAnimationBuilder<Rect?>(
                tween: RectTween(end: trou ?? Rect.fromCenter(center: ecran.center(Offset.zero), width: 0, height: 0)),
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                builder: (_, r, _) => CustomPaint(painter: _Voile(r, _pulse.value)),
              ),
            ),
          ),
        ),
        if (_pret)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            left: 16,
            right: 16,
            top: trou == null
                ? null
                : enBas!
                    ? (trou.bottom + 14).clamp(pad.top + 8, ecran.height - 260)
                    : null,
            bottom: trou == null
                ? ecran.height * 0.30
                : enBas!
                    ? null
                    : (ecran.height - trou.top + 14).clamp(pad.bottom + 8, ecran.height - 260),
            child: TweenAnimationBuilder<double>(
              key: ValueKey(_i),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Opacity(opacity: v.clamp(0, 1), child: Transform.scale(scale: 0.94 + 0.06 * v, child: child)),
              child: bulle,
            ),
          ),
      ],
    );
  }
}

class _Voile extends CustomPainter {
  final Rect? trou;
  final double pulse;
  _Voile(this.trou, this.pulse);

  @override
  void paint(Canvas canvas, Size size) {
    final fond = Path()..addRect(Offset.zero & size);
    final t = trou;
    if (t == null || t.isEmpty) {
      canvas.drawPath(fond, Paint()..color = const Color(0xB3000000));
      return;
    }
    final rr = RRect.fromRectAndRadius(t, const Radius.circular(16));
    canvas.drawPath(Path.combine(PathOperation.difference, fond, Path()..addRRect(rr)), Paint()..color = const Color(0xB3000000));
    canvas.drawRRect(
      rr.inflate(2 + 4 * pulse),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = AppColors.secondaryContainer.withValues(alpha: 1 - 0.6 * pulse),
    );
  }

  @override
  bool shouldRepaint(covariant _Voile old) => old.trou != trou || old.pulse != pulse;
}
