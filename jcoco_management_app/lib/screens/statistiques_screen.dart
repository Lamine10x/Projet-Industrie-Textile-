import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/constants/app_colors.dart';
import '../data/depot_atelier.dart';
import '../services/app_state.dart';

/// Couleurs des graphiques (validées : contraste ≥ 3:1 sur blanc, distinguables
/// pour les daltoniens). Indigo = détail / série unique, ocre = gros.
const Color _indigo = Color(0xFF3355B5);
const Color _ocre = Color(0xFFC8622A);
const Color _grille = Color(0xFFE6E3DD);

enum Periode { semaine, mois, saison, tout }

extension on Periode {
  String get libelle => switch (this) {
        Periode.semaine => '7 jours',
        Periode.mois => '30 jours',
        Periode.saison => 'Saison (janv.–juin)',
        Periode.tout => 'Tout',
      };
}

String _fcfa(int v) => NumberFormat.decimalPattern('fr_FR').format(v);

/// Résultats calculés pour une période (séparés de l'interface pour les tests).
class StatsVentes {
  final List<Vente> ventes;
  final DateTime debut;
  final DateTime fin;
  StatsVentes(this.ventes, this.debut, this.fin);

  factory StatsVentes.pour(List<Vente> toutes, Periode p, {DateTime? maintenant}) {
    final n = maintenant ?? DateTime.now();
    final aujourdhui = DateTime(n.year, n.month, n.day);
    final fin = aujourdhui.add(const Duration(days: 1));
    DateTime debut;
    switch (p) {
      case Periode.semaine:
        debut = aujourdhui.subtract(const Duration(days: 6));
      case Periode.mois:
        debut = aujourdhui.subtract(const Duration(days: 29));
      case Periode.saison:
        debut = DateTime(n.year, 1, 1);
      case Periode.tout:
        debut = toutes.isEmpty
            ? aujourdhui
            : toutes.map((v) => v.date).reduce((a, b) => a.isBefore(b) ? a : b);
        debut = DateTime(debut.year, debut.month, debut.day);
    }
    final finEffective = p == Periode.saison && n.month > 6 ? DateTime(n.year, 7, 1) : fin;
    final v = toutes.where((x) => !x.date.isBefore(debut) && x.date.isBefore(finEffective)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return StatsVentes(v, debut, finEffective);
  }

  int get recette => ventes.fold(0, (s, v) => s + v.total);
  int get pieces => ventes.fold(0, (s, v) => s + v.nombrePieces);
  int get panierMoyen => ventes.isEmpty ? 0 : recette ~/ ventes.length;
  int recetteRegime(String r) => ventes.where((v) => (v.regime == 'gros') == (r == 'gros')).fold(0, (s, v) => s + v.total);

  Map<String, int> get parMode {
    final m = <String, int>{};
    for (final v in ventes) {
      m[v.mode] = (m[v.mode] ?? 0) + v.total;
    }
    return Map.fromEntries(m.entries.toList()..sort((a, b) => b.value.compareTo(a.value)));
  }

  /// Pièces les plus vendues : libellé → (quantité, recette).
  List<MapEntry<String, (int, int)>> topPieces([int n = 5]) {
    final m = <String, (int, int)>{};
    for (final v in ventes) {
      for (final l in v.lignes) {
        final a = m[l.libelle] ?? (0, 0);
        m[l.libelle] = (a.$1 + l.quantite, a.$2 + l.total);
      }
    }
    final l = m.entries.toList()..sort((a, b) => b.value.$1.compareTo(a.value.$1));
    return l.take(n).toList();
  }

  /// Recette regroupée par jour (≤ 31 jours), par semaine (≤ 26 semaines) ou par mois.
  List<(String, String, int)> serie() {
    final jours = fin.difference(debut).inDays;
    final res = <(String, String, int)>[];
    if (jours <= 31) {
      for (var i = 0; i < jours; i++) {
        final d = debut.add(Duration(days: i));
        final total = ventes.where((v) => _memeJour(v.date, d)).fold(0, (s, v) => s + v.total);
        res.add((DateFormat('E d', 'fr_FR').format(d), DateFormat('EEEE d MMMM', 'fr_FR').format(d), total));
      }
    } else if (jours <= 182) {
      for (var d = debut; d.isBefore(fin); d = d.add(const Duration(days: 7))) {
        final f = d.add(const Duration(days: 7));
        final total = ventes.where((v) => !v.date.isBefore(d) && v.date.isBefore(f)).fold(0, (s, v) => s + v.total);
        res.add((DateFormat('d/M', 'fr_FR').format(d), 'Semaine du ${DateFormat('d MMMM', 'fr_FR').format(d)}', total));
      }
    } else {
      for (var d = DateTime(debut.year, debut.month); d.isBefore(fin); d = DateTime(d.year, d.month + 1)) {
        final f = DateTime(d.year, d.month + 1);
        final total = ventes.where((v) => !v.date.isBefore(d) && v.date.isBefore(f)).fold(0, (s, v) => s + v.total);
        res.add((DateFormat('MMM', 'fr_FR').format(d), DateFormat('MMMM yyyy', 'fr_FR').format(d), total));
      }
    }
    return res;
  }

  static bool _memeJour(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}

class StatistiquesScreen extends StatefulWidget {
  const StatistiquesScreen({super.key});

  @override
  State<StatistiquesScreen> createState() => _StatistiquesScreenState();
}

class _StatistiquesScreenState extends State<StatistiquesScreen> {
  Periode _periode = Periode.mois;
  bool _tableau = false;

  static const _modes = {'especes': 'Espèces', 'wave': 'Wave', 'orange': 'Orange Money', 'moov': 'Moov Money'};

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    final st = StatsVentes.pour(s.ventes, _periode);
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.primary,
        title: const Text('Historique & statistiques', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: Periode.values
                  .map((p) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(p.libelle),
                          selected: _periode == p,
                          onSelected: (_) => setState(() => _periode = p),
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: _periode == p ? Colors.white : AppColors.primary,
                          ),
                          showCheckmark: false,
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.9,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            children: [
              _tuile('Recette', '${_fcfa(st.recette)} F', Icons.payments_outlined),
              _tuile('Ventes', '${st.ventes.length}', Icons.receipt_long_outlined),
              _tuile('Panier moyen', '${_fcfa(st.panierMoyen)} F', Icons.shopping_bag_outlined),
              _tuile('Pièces vendues', '${st.pieces}', Icons.checkroom_outlined),
            ],
          ),
          const SizedBox(height: 18),
          if (st.ventes.isEmpty)
            _carte(
              titre: 'Aucune vente sur cette période',
              child: const Text(
                'Les ventes enregistrées à la Caisse apparaîtront ici, avec la recette par jour, la part gros / détail et les pièces les plus vendues.',
                style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant, height: 1.4),
              ),
            )
          else ...[
            _carte(
              titre: 'Recette',
              action: TextButton(
                onPressed: () => setState(() => _tableau = !_tableau),
                child: Text(_tableau ? 'Graphique' : 'Tableau', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.secondary)),
              ),
              child: _tableau ? _tableauSerie(st.serie()) : _GraphiqueBarres(serie: st.serie()),
            ),
            const SizedBox(height: 12),
            _carte(titre: 'Gros ou détail', child: _repartitionRegime(st)),
            const SizedBox(height: 12),
            _carte(
              titre: 'Modes de paiement',
              child: _barresHorizontales(st.parMode.entries.map((e) => (_modes[e.key] ?? e.key, e.value, '${_fcfa(e.value)} F')).toList()),
            ),
            const SizedBox(height: 12),
            _carte(
              titre: 'Pièces les plus vendues',
              child: _barresHorizontales(st.topPieces().map((e) => (e.key, e.value.$1, '${e.value.$1} pcs · ${_fcfa(e.value.$2)} F')).toList()),
            ),
            const SizedBox(height: 12),
            _carte(
              titre: 'Historique des ventes (${st.ventes.length})',
              child: Column(children: st.ventes.take(60).map(_ligneVente).toList()),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tuile(String libelle, String valeur, IconData icone) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _grille)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(children: [
              Icon(icone, size: 15, color: AppColors.onSurfaceVariant),
              const SizedBox(width: 5),
              Text(libelle, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant, fontWeight: FontWeight.w600)),
            ]),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(valeur, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.primary)),
            ),
          ],
        ),
      );

  Widget _carte({required String titre, required Widget child, Widget? action}) => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _grille)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(titre, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primary))),
              ?action,
            ]),
            const SizedBox(height: 10),
            child,
          ],
        ),
      );

  Widget _tableauSerie(List<(String, String, int)> serie) => Column(
        children: serie.reversed
            .where((e) => e.$3 > 0)
            .map((e) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    Expanded(child: Text(e.$2, style: const TextStyle(fontSize: 12))),
                    Text('${_fcfa(e.$3)} F', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ]),
                ))
            .toList(),
      );

  Widget _repartitionRegime(StatsVentes st) {
    final detail = st.recetteRegime('detail');
    final gros = st.recetteRegime('gros');
    final total = detail + gros;
    final pd = total == 0 ? 0 : (detail * 100 / total).round();
    Widget legende(Color c, String nom, int v, int pct) => Row(children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 6),
          Text('$nom · $pct %', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
          const SizedBox(width: 6),
          Text('${_fcfa(v)} F', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
        ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 14,
          child: Row(children: [
            if (detail > 0)
              Expanded(
                flex: detail,
                child: Container(decoration: BoxDecoration(color: _indigo, borderRadius: BorderRadius.circular(4))),
              ),
            if (detail > 0 && gros > 0) const SizedBox(width: 2),
            if (gros > 0)
              Expanded(
                flex: gros,
                child: Container(decoration: BoxDecoration(color: _ocre, borderRadius: BorderRadius.circular(4))),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        legende(_indigo, 'Détail', detail, pd),
        const SizedBox(height: 4),
        legende(_ocre, 'Gros', gros, total == 0 ? 0 : 100 - pd),
      ],
    );
  }

  Widget _barresHorizontales(List<(String, int, String)> lignes) {
    if (lignes.isEmpty) return const SizedBox.shrink();
    final max = lignes.map((e) => e.$2).reduce((a, b) => a > b ? a : b);
    return Column(
      children: lignes
          .map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(child: Text(e.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.primary))),
                      Text(e.$3, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.primary)),
                    ]),
                    const SizedBox(height: 4),
                    LayoutBuilder(
                      builder: (_, c) => Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: max == 0 ? 0 : (c.maxWidth * e.$2 / max).clamp(4.0, c.maxWidth),
                          height: 8,
                          decoration: const BoxDecoration(
                            color: _indigo,
                            borderRadius: BorderRadius.horizontal(right: Radius.circular(4)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ))
          .toList(),
    );
  }

  Widget _ligneVente(Vente v) {
    final mode = _modes[v.mode] ?? v.mode;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: _grille))),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(color: v.regime == 'gros' ? _ocre : _indigo, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(v.lignes.map((l) => '${l.quantite}× ${l.libelle}').join(', '),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                Text('${DateFormat('d MMM · HH:mm', 'fr_FR').format(v.date)} · $mode · ${v.regime == 'gros' ? 'Gros' : 'Détail'}',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.onSurfaceVariant)),
              ],
            ),
          ),
          Text('${_fcfa(v.total)} F', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.primary)),
        ],
      ),
    );
  }
}

/// Barres verticales de la recette ; toucher une barre affiche sa valeur.
class _GraphiqueBarres extends StatefulWidget {
  final List<(String, String, int)> serie;
  const _GraphiqueBarres({required this.serie});

  @override
  State<_GraphiqueBarres> createState() => _GraphiqueBarresState();
}

class _GraphiqueBarresState extends State<_GraphiqueBarres> {
  int? _choisie;

  @override
  void didUpdateWidget(covariant _GraphiqueBarres old) {
    super.didUpdateWidget(old);
    if (old.serie.length != widget.serie.length) _choisie = null;
  }

  @override
  Widget build(BuildContext context) {
    final serie = widget.serie;
    final max = serie.fold<int>(0, (m, e) => e.$3 > m ? e.$3 : m);
    final iMax = serie.indexWhere((e) => e.$3 == max);
    final i = _choisie ?? iMax;
    final pas = (serie.length / 6).ceil().clamp(1, 99);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(serie[i].$2, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
        Text('${_fcfa(serie[i].$3)} FCFA', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.primary)),
        const SizedBox(height: 10),
        SizedBox(
          height: 140,
          child: LayoutBuilder(builder: (context, c) {
            final largeur = c.maxWidth / serie.length;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => setState(() => _choisie = (d.localPosition.dx / largeur).floor().clamp(0, serie.length - 1)),
              onHorizontalDragUpdate: (d) => setState(() => _choisie = (d.localPosition.dx / largeur).floor().clamp(0, serie.length - 1)),
              child: CustomPaint(
                size: Size(c.maxWidth, 140),
                painter: _PeintreBarres(serie.map((e) => e.$3).toList(), max, i),
              ),
            );
          }),
        ),
        const SizedBox(height: 4),
        Row(
          children: List.generate(
            serie.length,
            (k) => Expanded(
              child: k % pas == 0
                  ? Text(serie[k].$1, maxLines: 1, overflow: TextOverflow.visible, softWrap: false,
                      style: const TextStyle(fontSize: 10.5, color: AppColors.onSurfaceVariant))
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );
  }
}

class _PeintreBarres extends CustomPainter {
  final List<int> valeurs;
  final int max;
  final int choisie;
  _PeintreBarres(this.valeurs, this.max, this.choisie);

  @override
  void paint(Canvas canvas, Size size) {
    final grille = Paint()
      ..color = _grille
      ..strokeWidth = 1;
    for (final f in [0.5, 1.0]) {
      final y = size.height * (1 - f);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grille);
    }
    canvas.drawLine(Offset(0, size.height), Offset(size.width, size.height), grille..color = const Color(0xFFBDB8B0));
    if (max == 0) return;
    final largeur = size.width / valeurs.length;
    final barre = (largeur - 2).clamp(1.0, 28.0);
    for (var i = 0; i < valeurs.length; i++) {
      final h = valeurs[i] / max * (size.height - 4);
      if (h <= 0) continue;
      final x = i * largeur + (largeur - barre) / 2;
      final r = RRect.fromRectAndCorners(
        Rect.fromLTWH(x, size.height - h, barre, h),
        topLeft: Radius.circular(barre < 8 ? barre / 2 : 4),
        topRight: Radius.circular(barre < 8 ? barre / 2 : 4),
      );
      canvas.drawRRect(r, Paint()..color = i == choisie ? _indigo : _indigo.withValues(alpha: 0.55));
    }
  }

  @override
  bool shouldRepaint(covariant _PeintreBarres old) => old.valeurs != valeurs || old.max != max || old.choisie != choisie;
}
