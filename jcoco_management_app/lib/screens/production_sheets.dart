import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/constants/app_colors.dart';
import '../services/app_state.dart';
import '../widgets/jcoco_visuels.dart';
import 'catalogue_formulaires.dart';

const _fond = Color(0xFFF7F2ED);
const _bordure = Color(0xFFE9DED5);

String _date(DateTime d) => DateFormat('d MMM · HH:mm', 'fr_FR').format(d);
String _pluriel(int n, String mot) => '$n $mot${n > 1 ? 's' : ''}';
double? _nombre(String v) => double.tryParse(v.replaceAll(',', '.').trim());

Future<T?> _ouvrir<T>(BuildContext context, Widget contenu) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _fond,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (_) => contenu,
    );

/// Cadre commun des feuilles : poignée, titre, contenu défilant.
class _Feuille extends StatelessWidget {
  final String titre;
  final String? sousTitre;
  final List<Widget> enfants;
  final GlobalKey<FormState>? cle;
  const _Feuille({required this.titre, this.sousTitre, required this.enfants, this.cle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        maxChildSize: 0.96,
        builder: (ctx, scroll) => Form(
          key: cle,
          // Column dans un défilement (et non ListView) : les champs hors écran sont aussi validés.
          child: SingleChildScrollView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(titre, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.primary)),
                          if (sousTitre != null) Text(sousTitre!, style: const TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    IconButton(tooltip: 'Fermer', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                  ],
                ),
                ...enfants,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget _section(String t) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(t, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.7, color: AppColors.onSurfaceVariant)),
    );

Widget _aide(String t) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(t, style: const TextStyle(fontSize: 12.5, height: 1.35, color: AppColors.onSurfaceVariant)),
    );

Widget _carte(Widget enfant) => Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _bordure)),
      child: enfant,
    );

Widget _boutonPrincipal(String texte, IconData icone, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(top: 22),
      child: SizedBox(
        height: 52,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.secondary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: onTap,
          icon: Icon(icone),
          label: Text(texte, style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.4)),
        ),
      ),
    );

Widget _compteur(String nom, int valeur, {String? detail, Color couleur = AppColors.secondary, VoidCallback? moins, VoidCallback? plus}) => Row(
      children: [
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nom, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
              if (detail != null) Text(detail, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
            ],
          ),
        ),
        IconButton(tooltip: 'Retirer : $nom', onPressed: moins, icon: const Icon(Icons.remove_circle_outline), color: couleur),
        SizedBox(
          width: 36,
          child: Text('$valeur', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.primary)),
        ),
        IconButton(tooltip: 'Ajouter : $nom', onPressed: plus, icon: const Icon(Icons.add_circle_outline), color: couleur),
      ],
    );

Widget _choixPiece(AppState s, PieceBatik? choisie, ValueChanged<PieceBatik?> onChanged, String libelle) => DropdownButtonFormField<PieceBatik>(
      key: ValueKey('piece-${choisie?.id}-${s.pieces.length}'),
      initialValue: s.pieces.contains(choisie) ? choisie : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: libelle, prefixIcon: iconeChamp(Icons.checkroom_outlined)),
      items: [
        for (final p in s.pieces) DropdownMenuItem(value: p, child: Text('${p.longueur} · ${p.nom}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5))),
      ],
      onChanged: onChanged,
      validator: (v) => v == null ? 'Choisissez une pièce' : null,
    );

Widget _choixCuve(AppState s, String choisie, ValueChanged<String> onChanged) => Wrap(
      spacing: 8,
      children: [
        for (final c in s.cuves)
          ChoiceChip(
            avatar: CircleAvatar(backgroundColor: Color(c.couleur)),
            showCheckmark: false,
            label: Text('${c.nom} · ${c.etat.toLowerCase()}'),
            selected: c.id == choisie,
            onSelected: (v) => onChanged(v ? c.id : ''),
          ),
      ],
    );

Widget _choixDate(BuildContext context, DateTime? date, ValueChanged<DateTime?> onChanged) => Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.secondary, padding: const EdgeInsets.symmetric(vertical: 13)),
            onPressed: () async {
              final auj = DateTime.now();
              final d = await showDatePicker(
                context: context,
                initialDate: date ?? auj.add(const Duration(days: 7)),
                firstDate: date != null && date.isBefore(auj) ? date : auj,
                lastDate: auj.add(const Duration(days: 730)),
                helpText: 'Lot à finir pour le',
              );
              if (d != null) onChanged(d);
            },
            icon: const Icon(Icons.event, size: 18),
            label: Text(date == null ? 'Choisir une date' : toBeginningOfSentenceCase(DateFormat('EEEE d MMMM', 'fr_FR').format(date))),
          ),
        ),
        if (date != null) IconButton(tooltip: 'Retirer la date', onPressed: () => onChanged(null), icon: const Icon(Icons.close)),
      ],
    );

/// Ligne de saisie d'une quantité de matière.
Widget _champMatiere(MatierePremiere m, TextEditingController ctrl, {required String detail, String? Function(String?)? validator, VoidCallback? onEdit}) => _carte(
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: CircleAvatar(radius: 17, backgroundColor: m.couleur, child: Icon(m.icone, color: Colors.white, size: 17)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.nom, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: AppColors.primary)),
                Text(detail, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 112,
            child: TextFormField(
              key: ValueKey('qte-${m.id}'),
              controller: ctrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => onEdit?.call(),
              decoration: InputDecoration(labelText: m.unite, hintText: '0', errorMaxLines: 2, isDense: true),
              validator: validator,
            ),
          ),
        ],
      ),
    );

// =============================================================================
// LANCER UN LOT
// =============================================================================

Future<LotAtelier?> ouvrirNouveauLot(BuildContext context, AppState s, {PieceBatik? piece}) => _ouvrir(context, _NouveauLot(s: s, piece: piece));

class _NouveauLot extends StatefulWidget {
  final AppState s;
  final PieceBatik? piece;
  const _NouveauLot({required this.s, this.piece});

  @override
  State<_NouveauLot> createState() => _NouveauLotState();
}

class _NouveauLotState extends State<_NouveauLot> {
  final _cle = GlobalKey<FormState>();
  final _artisan = TextEditingController();
  late final Map<String, TextEditingController> _qte = {for (final m in widget.s.matieres) m.id: TextEditingController()};
  final Set<String> _saisies = {}; // quantités modifiées à la main : on n'y touche plus
  late PieceBatik? _piece = widget.piece;
  int _nombrePieces = 1;
  String _cuve = '';
  DateTime? _prevu;

  @override
  void initState() {
    super.initState();
    _proposer();
  }

  @override
  void dispose() {
    _artisan.dispose();
    for (final c in _qte.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _proposer() {
    final p = _piece;
    if (p == null) return;
    final prevu = widget.s.matieresProposees(p, _nombrePieces);
    for (final e in _qte.entries) {
      if (_saisies.contains(e.key)) continue;
      final q = prevu[e.key];
      e.value.text = q == null ? '' : formaterQuantite(q);
    }
  }

  Future<void> _nouvellePiece() async {
    final avant = {...widget.s.pieces};
    await ouvrirFormulairePiece(context, widget.s, stockInitial: 0);
    if (!mounted) return;
    final ajoutees = widget.s.pieces.where((p) => !avant.contains(p));
    if (ajoutees.isEmpty) return;
    setState(() {
      _piece = ajoutees.first;
      _proposer();
    });
  }

  void _valider() {
    if (!_cle.currentState!.validate()) return;
    final consommations = [
      for (final m in widget.s.matieres)
        if ((_nombre(_qte[m.id]!.text) ?? 0) > 0) ConsommationLot(matiereId: m.id, nom: m.nom, unite: m.unite, quantite: _nombre(_qte[m.id]!.text)!),
    ];
    final lot = widget.s.lancerLot(piece: _piece!, pieces: _nombrePieces, artisan: _artisan.text.trim(), cuve: _cuve, prevu: _prevu, consommations: consommations);
    final basses = widget.s.matieres.where((m) => m.ratio < 1 && consommations.any((c) => c.matiereId == m.id)).map((m) => m.nom);
    Navigator.pop(context, lot);
    afficherNotification(context, basses.isEmpty ? 'Lot ${lot.id} lancé, matières retirées du stock' : 'Lot lancé. À racheter : ${basses.join(', ')}');
  }

  @override
  Widget build(BuildContext context) {
    return _Feuille(
      cle: _cle,
      titre: 'Nouveau lot',
      sousTitre: 'Les matières sont retirées du stock au lancement',
      enfants: [
        _section('PIÈCE ET TAILLE'),
        _choixPiece(
          widget.s,
          _piece,
          (p) => setState(() {
            _piece = p;
            _proposer();
          }),
          'Pièce à fabriquer',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(onPressed: _nouvellePiece, icon: const Icon(Icons.add, size: 18), label: const Text('Créer une autre pièce ou taille')),
        ),
        _carte(_compteur(
          'Nombre de pièces',
          _nombrePieces,
          detail: _piece == null ? null : 'Taille : ${_piece!.longueur}',
          moins: _nombrePieces > 1
              ? () => setState(() {
                    _nombrePieces--;
                    _proposer();
                  })
              : null,
          plus: () => setState(() {
            _nombrePieces++;
            _proposer();
          }),
        )),
        _section('MATIÈRES UTILISÉES'),
        _aide(widget.s.matieres.isEmpty
            ? 'Aucune matière enregistrée : ajoutez-les dans l’onglet Stocks.'
            : 'Le tissu est calculé selon la taille. Les autres quantités reprennent votre dernier lot de la même pièce. Corrigez si besoin.'),
        for (final m in widget.s.matieres)
          _champMatiere(
            m,
            _qte[m.id]!,
            detail: 'En stock : ${m.formater(m.quantite)} ${m.unite}',
            onEdit: () => _saisies.add(m.id),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              final q = _nombre(v);
              if (q == null || q < 0) return 'Nombre requis';
              return q > m.quantite + 0.0001 ? 'Stock insuffisant' : null;
            },
          ),
        _section('ARTISAN'),
        TextFormField(
          controller: _artisan,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: 'Responsable du lot', prefixIcon: iconeChamp(Icons.person_outline)),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Indiquez qui réalise ce lot' : null,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final a in widget.s.artisansConnus) ActionChip(label: Text(a), onPressed: () => setState(() => _artisan.text = a)),
          ],
        ),
        _section('À FINIR POUR LE (FACULTATIF)'),
        _choixDate(context, _prevu, (d) => setState(() => _prevu = d)),
        if (widget.s.cuves.isNotEmpty) ...[
          _section('CUVE (FACULTATIF)'),
          _choixCuve(widget.s, _cuve, (c) => setState(() => _cuve = c)),
        ],
        _boutonPrincipal('LANCER LE LOT', Icons.playlist_add_check, _valider),
      ],
    );
  }
}

// =============================================================================
// CONTRÔLE QUALITÉ
// =============================================================================

Future<void> ouvrirControleQualite(BuildContext context, AppState s, LotAtelier lot) => _ouvrir(context, _Controle(s: s, lot: lot));

class _Controle extends StatefulWidget {
  final AppState s;
  final LotAtelier lot;
  const _Controle({required this.s, required this.lot});

  @override
  State<_Controle> createState() => _ControleState();
}

class _ControleState extends State<_Controle> {
  final _cle = GlobalKey<FormState>();
  final _note = TextEditingController();
  late int _conformes = widget.lot.pieces;
  int _reprises = 0;
  int _rebuts = 0;
  final Set<String> _defauts = {};
  bool _defautManquant = false;
  late PieceBatik? _piece = widget.s.pieceParId(widget.lot.pieceId);

  int get _total => _conformes + _reprises + _rebuts;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// Écarter une pièce la retire des conformes ; annuler l'y remet.
  void _ecarter(int sens, void Function() appliquer) => setState(() {
        appliquer();
        _conformes = (_conformes - sens).clamp(0, 1 << 31);
      });

  void _valider() {
    final manque = _reprises + _rebuts > 0 && _defauts.isEmpty;
    setState(() => _defautManquant = manque);
    if (!_cle.currentState!.validate() || manque || _total == 0) return;
    widget.s.controlerLot(
      widget.lot,
      ControleQualite(
        date: DateTime.now(),
        conformes: _conformes,
        reprises: _reprises,
        rebuts: _rebuts,
        defauts: _reprises + _rebuts > 0 ? _defauts.toList() : const [],
        note: _note.text.trim(),
      ),
      piece: _piece,
    );
    Navigator.pop(context);
    afficherNotification(
      context,
      [
        if (_conformes > 0) '+${_pluriel(_conformes, 'pièce')} en stock',
        if (_reprises > 0) '$_reprises à reprendre en cuve',
        if (_rebuts > 0) '$_rebuts au rebut',
      ].join(' · '),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lot = widget.lot;
    return _Feuille(
      cle: _cle,
      titre: 'Contrôle qualité',
      sousTitre: '${lot.motif} · ${lot.taille}',
      enfants: [
        _section('À VÉRIFIER SUR CHAQUE PIÈCE'),
        _aide('Teinte uniforme, motif net, cire entièrement retirée, aucune tache ni trou, longueur de ${lot.longueur == 'Rouleau' ? 'rouleau' : lot.longueur}.'),
        _section('RÉSULTAT'),
        _carte(Column(
          children: [
            _compteur('Conformes', _conformes,
                detail: 'Ajoutées au stock à vendre',
                couleur: AppColors.emeraldSuccess,
                moins: _conformes > 0 ? () => setState(() => _conformes--) : null,
                plus: () => setState(() => _conformes++)),
            const Divider(height: 8),
            _compteur('À reprendre', _reprises,
                detail: 'Repartent à l’étape Cuves',
                moins: _reprises > 0 ? () => _ecarter(-1, () => _reprises--) : null,
                plus: () => _ecarter(1, () => _reprises++)),
            const Divider(height: 8),
            _compteur('Rebut', _rebuts,
                detail: 'Invendables, retirées du lot',
                couleur: AppColors.error,
                moins: _rebuts > 0 ? () => _ecarter(-1, () => _rebuts--) : null,
                plus: () => _ecarter(1, () => _rebuts++)),
          ],
        )),
        Text(
          '${_pluriel(_total, 'pièce')} contrôlée${_total > 1 ? 's' : ''} sur ${lot.pieces} prévue${lot.pieces > 1 ? 's' : ''}',
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _total == lot.pieces ? AppColors.onSurfaceVariant : AppColors.secondary),
        ),
        if (_reprises + _rebuts > 0) ...[
          _section('DÉFAUTS CONSTATÉS'),
          Wrap(
            spacing: 8,
            children: [
              for (final d in DefautsQualite.tous)
                FilterChip(label: Text(d), selected: _defauts.contains(d), onSelected: (v) => setState(() => v ? _defauts.add(d) : _defauts.remove(d))),
            ],
          ),
          if (_defautManquant && _defauts.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text('Choisissez au moins un défaut.', style: TextStyle(fontSize: 12.5, color: AppColors.error)),
            ),
        ],
        if (_conformes > 0) ...[
          _section('RANGER DANS LE CATALOGUE'),
          _choixPiece(widget.s, _piece, (p) => setState(() => _piece = p), 'Pièce dont le stock augmente'),
          if (_piece != null && _piece!.longueur != lot.longueur)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Attention : cette pièce est en ${_piece!.longueur}, le lot en ${lot.longueur}.', style: const TextStyle(fontSize: 12.5, color: AppColors.error)),
            ),
        ],
        _section('REMARQUE (FACULTATIF)'),
        TextFormField(controller: _note, maxLines: 2, decoration: const InputDecoration(labelText: 'Ex : bain trop clair sur deux pièces')),
        _boutonPrincipal('VALIDER LE CONTRÔLE', Icons.verified_outlined, _valider),
      ],
    );
  }
}

// =============================================================================
// FICHE D'UN LOT
// =============================================================================

Future<void> ouvrirFicheLot(BuildContext context, AppState s, LotAtelier lot) => _ouvrir(
      context,
      ListenableBuilder(listenable: s, builder: (c, _) => _FicheLot(s: s, lot: lot)),
    );

class _FicheLot extends StatelessWidget {
  final AppState s;
  final LotAtelier lot;
  const _FicheLot({required this.s, required this.lot});

  Widget _ligne(String gauche, String droite) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(gauche, style: const TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant))),
            const SizedBox(width: 12),
            Expanded(
              child: Text(droite, textAlign: TextAlign.end, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
            ),
          ],
        ),
      );

  Future<void> _effacer(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Effacer le lot ${lot.id} ?'),
        content: const Text('Ses contrôles ne comptent plus dans le bilan du mois. Le stock ne change pas.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Garder')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Effacer', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    Navigator.pop(context);
    s.effacerLotTermine(lot);
    afficherNotification(context, 'Lot effacé de l’historique');
  }

  Future<void> _annuler(BuildContext context) async {
    final rendre = lot.etape == 1 && lot.consommations.isNotEmpty;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Supprimer le lot ${lot.id} ?'),
        content: Text(rendre
            ? 'Les matières retirées au lancement reviennent dans le stock.'
            : 'Le lot disparaît définitivement. Les matières déjà utilisées ne reviennent pas dans le stock.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Garder le lot')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Supprimer le lot', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    Navigator.pop(context);
    s.annulerLot(lot);
    afficherNotification(context, rendre ? 'Lot supprimé, matières rendues au stock' : 'Lot supprimé');
  }

  @override
  Widget build(BuildContext context) {
    return _Feuille(
      titre: lot.motif,
      sousTitre: lot.id,
      enfants: [
        _section('LE LOT'),
        _carte(Column(
          children: [
            _ligne('Étape', lot.estTermine ? 'Terminé' : AppState.nomsEtapes[lot.etape - 1]),
            _ligne('Taille', lot.longueur),
            _ligne('Pièces lancées', '${lot.piecesLancees}'),
            if (!lot.estTermine && lot.pieces != lot.piecesLancees) _ligne('Encore en fabrication', '${lot.pieces}'),
            _ligne('Artisan', lot.artisan),
            if (s.cuveParId(lot.cuve) != null) _ligne('Cuve', s.cuveParId(lot.cuve)!.nom),
            if (lot.estTermine && lot.prevu != null) _ligne('Prévu le', DateFormat('d MMMM', 'fr_FR').format(lot.prevu!)),
          ],
        )),
        if (!lot.estTermine) ...[
          _section(lot.enRetard ? 'À FINIR POUR LE · EN RETARD' : 'À FINIR POUR LE'),
          _choixDate(context, lot.prevu, (d) => s.planifierLot(lot, d)),
          if (lot.etape <= LotAtelier.etapeReprise && s.cuves.isNotEmpty) ...[
            _section('CUVE'),
            _choixCuve(s, lot.cuve, (c) => s.affecterCuve(lot, c)),
          ],
        ],
        _section('MATIÈRES UTILISÉES'),
        if (lot.consommations.isEmpty) _aide('Aucune matière enregistrée pour ce lot.'),
        if (lot.consommations.isNotEmpty)
          _carte(Column(children: [for (final c in lot.consommations) _ligne(c.nom, '${formaterQuantite(c.quantite)} ${c.unite}')])),
        if (lot.passages.isNotEmpty) ...[
          _section('SUIVI DES ÉTAPES'),
          _carte(Column(
            children: [
              for (final p in lot.passages) _ligne(p.etape >= LotAtelier.etapeTermine ? 'Terminé' : AppState.nomsEtapes[p.etape - 1], _date(p.date)),
            ],
          )),
        ],
        if (lot.controles.isNotEmpty) ...[
          _section('CONTRÔLES QUALITÉ'),
          for (final c in lot.controles)
            _carte(Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ligne(_date(c.date), '${c.conformes} conforme${c.conformes > 1 ? 's' : ''} sur ${c.controlees}'),
                if (c.reprises > 0) _ligne('À reprendre', '${c.reprises}'),
                if (c.rebuts > 0) _ligne('Rebut', '${c.rebuts}'),
                if (c.defauts.isNotEmpty) _ligne('Défauts', c.defauts.join(', ')),
                if (c.note.isNotEmpty) Text(c.note, style: const TextStyle(fontSize: 12.5, fontStyle: FontStyle.italic)),
              ],
            )),
        ],
        if (lot.estTermine)
          TextButton.icon(
            onPressed: () => _effacer(context),
            icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
            label: const Text('Effacer de l’historique', style: TextStyle(color: AppColors.error)),
          ),
        if (!lot.estTermine) ...[
          if (lot.etape >= LotAtelier.etapeControle)
            _boutonPrincipal('CONTRÔLER LA QUALITÉ', Icons.verified_outlined, () {
              final navigateur = Navigator.of(context);
              navigateur.pop();
              ouvrirControleQualite(navigateur.context, s, lot);
            })
          else
            _boutonPrincipal('PASSER À : ${AppState.nomsEtapes[lot.etape].toUpperCase()}', Icons.arrow_forward, () => s.validerEtape(lot)),
          const SizedBox(height: 8),
          if (lot.etape > 1)
            TextButton.icon(
              onPressed: () => s.revenirEtape(lot),
              icon: const Icon(Icons.undo, size: 18),
              label: Text('Revenir à : ${AppState.nomsEtapes[lot.etape - 2]}'),
            ),
          if (lot.controles.isEmpty)
            TextButton.icon(
              onPressed: () => _annuler(context),
              icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
              label: const Text('Supprimer ce lot', style: TextStyle(color: AppColors.error)),
            ),
        ],
      ],
    );
  }
}

// =============================================================================
// LOTS TERMINÉS
// =============================================================================

Future<void> ouvrirLotsTermines(BuildContext context, AppState s) => _ouvrir(
      context,
      ListenableBuilder(listenable: s, builder: (_, _) => _Feuille(
        titre: 'Lots terminés',
        sousTitre: 'Touchez un lot pour revoir ses matières et ses contrôles',
        enfants: [
          const SizedBox(height: 14),
          if (s.lotsTermines.isEmpty) _aide('Aucun lot terminé. Un lot se termine après son contrôle qualité.'),
          for (final lot in s.lotsTermines)
            Builder(
              builder: (c) => InkWell(
                onTap: () => ouvrirFicheLot(c, s, lot),
                child: _carte(Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(lot.motif, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
                          Text('${lot.longueur} · ${lot.artisan}${lot.termine == null ? '' : ' · ${_date(lot.termine!)}'}',
                              style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('${lot.conformes} / ${lot.piecesLancees}',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: lot.rebuts == 0 ? AppColors.emeraldSuccess : AppColors.secondary)),
                    const Icon(Icons.chevron_right, color: AppColors.outline),
                  ],
                )),
              ),
            ),
        ],
      )),
    );

// =============================================================================
// RÉCEPTION D'UNE LIVRAISON
// =============================================================================

Future<void> ouvrirReceptionLivraison(BuildContext context, AppState s) => _ouvrir(context, _Reception(s: s));

class _Reception extends StatefulWidget {
  final AppState s;
  const _Reception({required this.s});

  @override
  State<_Reception> createState() => _ReceptionState();
}

class _ReceptionState extends State<_Reception> {
  final _cle = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _qte = {for (final m in widget.s.matieres) m.id: TextEditingController()};

  @override
  void dispose() {
    for (final c in _qte.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _valider() {
    if (!_cle.currentState!.validate()) return;
    var n = 0;
    for (final m in widget.s.matieres) {
      final q = _nombre(_qte[m.id]!.text) ?? 0;
      if (q <= 0) continue;
      widget.s.enregistrerReception(m, q);
      n++;
    }
    if (n == 0) {
      afficherNotification(context, 'Indiquez au moins une quantité reçue', erreur: true);
      return;
    }
    Navigator.pop(context);
    afficherNotification(context, 'Livraison enregistrée : ${_pluriel(n, 'matière')} mise${n > 1 ? 's' : ''} à jour');
  }

  @override
  Widget build(BuildContext context) => _Feuille(
        cle: _cle,
        titre: 'Réceptionner une livraison',
        sousTitre: 'Indiquez ce qui est vraiment arrivé, laissez vide le reste',
        enfants: [
          const SizedBox(height: 14),
          if (widget.s.matieres.isEmpty) _aide('Aucune matière enregistrée. Ajoutez-en une depuis l’onglet Stocks.'),
          for (final m in widget.s.matieres)
            _champMatiere(
              m,
              _qte[m.id]!,
              detail: 'En stock : ${m.formater(m.quantite)} · seuil : ${m.formater(m.seuil)} ${m.unite}',
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null;
                final q = _nombre(v);
                return q == null || q < 0 ? 'Nombre requis' : null;
              },
            ),
          if (widget.s.matieres.isNotEmpty) _boutonPrincipal('ENREGISTRER LA LIVRAISON', Icons.local_shipping_outlined, _valider),
        ],
      );
}

// =============================================================================
// MOUVEMENTS DE STOCK
// =============================================================================

Future<void> ouvrirMouvements(BuildContext context, AppState s) => _ouvrir(context, _Mouvements(s: s));

class _Mouvements extends StatefulWidget {
  final AppState s;
  const _Mouvements({required this.s});

  @override
  State<_Mouvements> createState() => _MouvementsState();
}

class _MouvementsState extends State<_Mouvements> {
  String? _type;

  @override
  Widget build(BuildContext context) {
    final liste = widget.s.mouvements.where((m) => _type == null || m.type == _type).toList();
    return _Feuille(
      titre: 'Mouvements de stock',
      sousTitre: 'Chaque entrée et chaque sortie, de la plus récente à la plus ancienne',
      enfants: [
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final (t, nom) in [(null, 'Tout'), (MouvementStock.matiere, 'Matières'), (MouvementStock.piece, 'Pièces finies')])
              ChoiceChip(label: Text(nom), selected: _type == t, onSelected: (_) => setState(() => _type = t)),
          ],
        ),
        const SizedBox(height: 10),
        if (liste.isEmpty) _aide('Aucun mouvement pour le moment. Réceptions, lots, ventes et corrections apparaîtront ici.'),
        for (final m in liste)
          _carte(Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.libelle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: AppColors.primary)),
                    Text('${m.motif} · ${_date(m.date)}', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text('${m.quantite > 0 ? '+' : '−'}${formaterQuantite(m.quantite.abs())} ${m.unite}',
                  style: TextStyle(fontWeight: FontWeight.w900, color: m.quantite > 0 ? AppColors.emeraldSuccess : AppColors.secondary)),
            ],
          )),
      ],
    );
  }
}

// =============================================================================
// CUVE DE TEINTURE
// =============================================================================

Future<void> ouvrirCuve(BuildContext context, AppState s, {CuveTeinture? cuve}) => _ouvrir(context, _FicheCuve(s: s, cuve: cuve));

class _FicheCuve extends StatefulWidget {
  final AppState s;
  final CuveTeinture? cuve;
  const _FicheCuve({required this.s, this.cuve});

  @override
  State<_FicheCuve> createState() => _FicheCuveState();
}

class _FicheCuveState extends State<_FicheCuve> {
  final _cle = GlobalKey<FormState>();
  late final _nom = TextEditingController(text: widget.cuve?.nom ?? '');
  late final _temperature = TextEditingController(text: widget.cuve?.temperature?.toString() ?? '');
  late String _etat = widget.cuve?.etat ?? CuveTeinture.etats[1];
  late int _couleur = widget.cuve?.couleur ?? CuveTeinture.couleurs.first;
  late int? _niveau = widget.cuve?.niveau;

  @override
  void dispose() {
    _nom.dispose();
    _temperature.dispose();
    super.dispose();
  }

  void _valider() {
    if (!_cle.currentState!.validate()) return;
    final c = widget.cuve ?? CuveTeinture(id: widget.s.nouvelId('CUVE'), nom: '', couleur: _couleur);
    c
      ..nom = _nom.text.trim()
      ..couleur = _couleur
      ..etat = _etat
      ..niveau = _niveau
      ..temperature = int.tryParse(_temperature.text.trim())
      ..releve = DateTime.now();
    widget.s.enregistrerCuve(c);
    Navigator.pop(context);
    afficherNotification(context, 'Cuve « ${c.nom} » mise à jour');
  }

  Future<void> _supprimer() async {
    final c = widget.cuve!;
    if (widget.s.lotsDansCuve(c).isNotEmpty) {
      afficherNotification(context, 'Un lot est encore dans cette cuve', erreur: true);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Supprimer la cuve « ${c.nom} » ?'),
        content: const Text('Les lots déjà terminés sont conservés.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Garder')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Supprimer', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    widget.s.supprimerCuve(c);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => _Feuille(
        cle: _cle,
        titre: widget.cuve == null ? 'Nouvelle cuve' : 'Cuve « ${widget.cuve!.nom} »',
        sousTitre: widget.cuve?.releve == null ? 'Aucun relevé pour le moment' : 'Dernier relevé : ${_date(widget.cuve!.releve!)}',
        enfants: [
          _section('ÉTAT'),
          Wrap(
            spacing: 8,
            children: [
              for (final e in CuveTeinture.etats) ChoiceChip(label: Text(e), selected: e == _etat, onSelected: (_) => setState(() => _etat = e)),
            ],
          ),
          _section(_niveau == null ? 'NIVEAU DU BAIN · NON RELEVÉ' : 'NIVEAU DU BAIN · $_niveau %'),
          Slider(
            value: (_niveau ?? 0).toDouble(),
            max: 100,
            divisions: 20,
            label: '${_niveau ?? 0} %',
            onChanged: (v) => setState(() => _niveau = v.round()),
          ),
          _section('TEMPÉRATURE (FACULTATIF)'),
          TextFormField(
            controller: _temperature,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Température', suffixText: '°C'),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              final t = int.tryParse(v.trim());
              return t == null || t < 0 || t > 100 ? 'Entre 0 et 100 °C' : null;
            },
          ),
          _section('NOM ET COULEUR'),
          TextFormField(
            controller: _nom,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Nom de la cuve'),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Nom requis' : null,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            children: [
              for (final (i, c) in CuveTeinture.couleurs.indexed)
                IconButton(
                  tooltip: 'Couleur ${i + 1}',
                  onPressed: () => setState(() => _couleur = c),
                  icon: CircleAvatar(radius: 17, backgroundColor: Color(c), child: c == _couleur ? const Icon(Icons.check, color: Colors.white, size: 18) : null),
                ),
            ],
          ),
          _boutonPrincipal('ENREGISTRER LE RELEVÉ', Icons.check_circle_outline, _valider),
          if (widget.cuve != null)
            TextButton.icon(
              onPressed: _supprimer,
              icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
              label: const Text('Supprimer cette cuve', style: TextStyle(color: AppColors.error)),
            ),
        ],
      );
}

// =============================================================================
// PLANNING DE LA SAISON (JANVIER À JUIN)
// =============================================================================

/// Demande l'objectif d'un mois ; un champ vide le retire.
Future<void> modifierObjectif(BuildContext context, AppState s, DateTime mois) async {
  final ctrl = TextEditingController(text: s.objectifDe(mois)?.toString() ?? '');
  final texte = await showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text('Objectif de ${DateFormat('MMMM yyyy', 'fr_FR').format(mois)}'),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Pièces conformes à produire', helperText: 'Laissez vide pour retirer l’objectif'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Annuler')),
        TextButton(onPressed: () => Navigator.pop(d, ctrl.text.trim()), child: const Text('Enregistrer')),
      ],
    ),
  );
  if (texte == null) return;
  s.definirObjectif(mois, int.tryParse(texte));
}

Future<void> ouvrirPlanning(BuildContext context, AppState s) => _ouvrir(
      context,
      ListenableBuilder(
        listenable: s,
        builder: (c, _) {
          final mois = AppState.moisDeSaison();
          final objectif = mois.fold<int>(0, (t, m) => t + (s.objectifDe(m) ?? 0));
          final reste = mois.fold<int>(0, (t, m) => t + ((s.objectifDe(m) ?? 0) - s.piecesConformes(m)).clamp(0, 1 << 31));
          final dates = s.lots.where((l) => l.prevu != null).toList()..sort((a, b) => a.prevu!.compareTo(b.prevu!));
          return _Feuille(
            titre: 'Saison ${mois.first.year}',
            sousTitre: 'De janvier à juin. Touchez un mois pour fixer son objectif',
            enfants: [
              const SizedBox(height: 14),
              for (final m in mois)
                InkWell(
                  onTap: () => modifierObjectif(c, s, m),
                  child: _carte(Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(toBeginningOfSentenceCase(DateFormat('MMMM', 'fr_FR').format(m)),
                                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
                          ),
                          Text(s.objectifDe(m) == null ? 'Objectif à fixer' : '${s.piecesConformes(m)} sur ${_pluriel(s.objectifDe(m)!, 'pièce')}',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.secondary)),
                        ],
                      ),
                      if (s.objectifDe(m) != null) ...[
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: (s.piecesConformes(m) / s.objectifDe(m)!).clamp(0.0, 1.0),
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(4),
                          backgroundColor: AppColors.surfaceContainerHigh,
                          color: AppColors.emeraldSuccess,
                        ),
                      ],
                    ],
                  )),
                ),
              if (objectif > 0) ...[
                _section('BESOIN DE TISSU'),
                _aide('Reste ${_pluriel(reste, 'pièce')} à produire sur la saison, soit au plus ${NumberFormat.decimalPattern('fr_FR').format(reste * 4)} yards de tissu en format 4 yards. '
                    'Le tissu des lots déjà lancés est compris dans ce total.'),
              ],
              _section('LOTS À FINIR'),
              if (dates.isEmpty) _aide('Aucun lot n’a de date prévue. Ajoutez-en une depuis la fiche d’un lot.'),
              for (final l in dates)
                InkWell(
                  onTap: () => ouvrirFicheLot(c, s, l),
                  child: _carte(Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.motif, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
                            Text('${l.taille} · ${AppState.nomsEtapes[l.etape - 1]}', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                          ],
                        ),
                      ),
                      Text(echeance(l), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: l.enRetard ? AppColors.error : AppColors.secondary)),
                    ],
                  )),
                ),
            ],
          );
        },
      ),
    );

/// « Prévu le 22 déc. » ou « En retard (15 déc.) ».
String echeance(LotAtelier l) {
  final d = DateFormat('d MMM', 'fr_FR').format(l.prevu!);
  return l.enRetard ? 'En retard ($d)' : 'Prévu le $d';
}
