import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:intl/intl.dart';
import '../core/constants/app_colors.dart';
import '../models/reservation_atelier.dart';
import '../services/agenda_service.dart';
import '../services/app_state.dart';
import '../services/rappels_service.dart';
import '../tutoriels/tutoriels.dart';
import '../services/whatsapp_service.dart';
import '../widgets/jcoco_visuels.dart';

String _fcfa(int v) => '${NumberFormat.decimalPattern('fr_FR').format(v)} F';
String _jourLong(DateTime d) => toBeginningOfSentenceCase(DateFormat('EEEE d MMMM', 'fr_FR').format(d));
String _heure(DateTime d) => DateFormat('HH:mm').format(d);

bool _memeJour(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

// =============================================================================
// VUE PRINCIPALE : CALENDRIER DES ATELIERS CLIENTS
// =============================================================================

class AteliersClientsVue extends StatefulWidget {
  final AppState state;
  const AteliersClientsVue({super.key, required this.state});

  @override
  State<AteliersClientsVue> createState() => _AteliersClientsVueState();
}

class _AteliersClientsVueState extends State<AteliersClientsVue> {
  DateTime _mois = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _jour = DateTime.now();
  int _sens = 1; // sens de l'animation au changement de mois

  AppState get s => widget.state;

  void _changerMois(int delta) {
    setState(() {
      _sens = delta;
      _mois = DateTime(_mois.year, _mois.month + delta);
    });
  }

  @override
  Widget build(BuildContext context) {
    final duJour = s.reservationsDuJour(_jour);
    final prochain = s.prochainAtelier;
    return Stack(
      children: [
        ListView(
          scrollCacheExtent: const ScrollCacheExtent.pixels(4000),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
          children: [
            if (prochain != null) _CarteProchainAtelier(r: prochain, onTap: () => ouvrirFicheReservation(context, s, prochain)),
            const SizedBox(height: 14),
            repere(Reperes.calendrier, _calendrier()),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(_jourLong(_jour), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary)),
                ),
                Text('${duJour.length} atelier${duJour.length > 1 ? 's' : ''}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.secondary)),
              ],
            ),
            const SizedBox(height: 10),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: Column(
                key: ValueKey('${_jour.toIso8601String()}-${duJour.length}-${duJour.map((r) => r.statut.index).join()}'),
                children: duJour.isEmpty
                    ? [_aucunAtelier()]
                    : [
                        for (var i = 0; i < duJour.length; i++)
                          ApparitionDecalee(
                            index: i,
                            child: _CarteReservation(r: duJour[i], onTap: () => ouvrirFicheReservation(context, s, duJour[i])),
                          ),
                      ],
              ),
            ),
          ],
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            key: Reperes.nouvelAtelier,
            heroTag: 'nouvel-atelier',
            backgroundColor: AppColors.secondary,
            foregroundColor: Colors.white,
            onPressed: () async {
              final r = await ouvrirFormulaireReservation(context, s, dateInitiale: _jour);
              if (r != null && mounted) setState(() => _jour = r.debut);
            },
            icon: const Icon(Icons.add),
            label: const Text('Nouvel atelier', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
  }

  Widget _aucunAtelier() => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE9DED5)),
        ),
        child: Column(
          children: [
            Icon(Icons.event_available, size: 36, color: AppColors.secondary.withValues(alpha: 0.5)),
            const SizedBox(height: 8),
            const Text('Aucun atelier ce jour-là', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
            const SizedBox(height: 2),
            const Text('Touchez « Nouvel atelier » pour ajouter une réservation.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
          ],
        ),
      );

  Widget _calendrier() {
    final premier = DateTime(_mois.year, _mois.month, 1);
    final decalage = (premier.weekday + 6) % 7; // lundi = 0
    final nbJours = DateTime(_mois.year, _mois.month + 1, 0).day;
    final cases = decalage + nbJours;
    final lignes = (cases / 7).ceil();
    final aujourdhui = DateTime.now();

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 14, offset: Offset(0, 4))],
      ),
      child: Column(
        children: [
          // En-tête du mois
          Container(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xFF0F1B33), Color(0xFF1A2B4C)]),
            ),
            child: Row(
              children: [
                IconButton(onPressed: () => _changerMois(-1), icon: const Icon(Icons.chevron_left, color: Colors.white)),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      toBeginningOfSentenceCase(DateFormat('MMMM yyyy', 'fr_FR').format(_mois)),
                      key: ValueKey(_mois),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                IconButton(onPressed: () => _changerMois(1), icon: const Icon(Icons.chevron_right, color: Colors.white)),
              ],
            ),
          ),
          const FriseBassam(hauteur: 8),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
            child: Row(
              children: ['L', 'M', 'M', 'J', 'V', 'S', 'D']
                  .map((j) => Expanded(
                        child: Center(
                          child: Text(j, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.onSurfaceVariant)),
                        ),
                      ))
                  .toList(),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(position: Tween(begin: Offset(0.08 * _sens, 0), end: Offset.zero).animate(anim), child: child),
            ),
            child: Padding(
              key: ValueKey(_mois),
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
              child: Column(
                children: List.generate(lignes, (l) {
                  return Row(
                    children: List.generate(7, (c) {
                      final n = l * 7 + c - decalage + 1;
                      if (n < 1 || n > nbJours) return const Expanded(child: SizedBox(height: 46));
                      final d = DateTime(_mois.year, _mois.month, n);
                      final resas = s.reservationsDuJour(d).where((r) => r.statut != StatutReservation.annulee).toList();
                      final selec = _memeJour(d, _jour);
                      final auj = _memeJour(d, aujourdhui);
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _jour = d),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            height: 46,
                            margin: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: selec ? AppColors.secondary : (resas.isNotEmpty ? AppColors.secondary.withValues(alpha: 0.07) : Colors.transparent),
                              borderRadius: BorderRadius.circular(12),
                              border: auj && !selec ? Border.all(color: AppColors.secondary, width: 1.5) : null,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$n',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: selec || auj ? FontWeight.w900 : FontWeight.w600,
                                    color: selec ? Colors.white : AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: resas
                                      .take(3)
                                      .map((r) => Container(
                                            width: 5,
                                            height: 5,
                                            margin: const EdgeInsets.symmetric(horizontal: 1),
                                            decoration: BoxDecoration(
                                              color: selec ? Colors.white : r.statut.couleur,
                                              shape: BoxShape.circle,
                                            ),
                                          ))
                                      .toList(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Carte « Prochain atelier » avec compte à rebours
// -----------------------------------------------------------------------------

class _CarteProchainAtelier extends StatelessWidget {
  final ReservationAtelier r;
  final VoidCallback onTap;
  const _CarteProchainAtelier({required this.r, required this.onTap});

  String _dans() {
    final d = r.debut.difference(DateTime.now());
    if (d.isNegative) return 'En cours';
    if (d.inDays >= 2) return 'Dans ${d.inDays} jours';
    if (_memeJour(r.debut, DateTime.now().add(const Duration(days: 1)))) return 'Demain à ${_heure(r.debut)}';
    if (d.inHours >= 1) return 'Dans ${d.inHours} h ${d.inMinutes % 60} min';
    return 'Dans ${d.inMinutes} min';
  }

  @override
  Widget build(BuildContext context) {
    final prep = r.avancementPreparation;
    return PressionAnimee(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFB24822), Color(0xFF7B290F)]),
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [BoxShadow(color: Color(0x40A23E18), blurRadius: 16, offset: Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.notifications_active, color: Color(0xFFFFDBCF), size: 16),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text('PROCHAIN ATELIER CLIENT',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Color(0xFFFFDBCF), fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
                  child: Text(_dans(), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(r.client, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text('${r.formule.nom} · ${r.participantsTexte} · ${_jourLong(r.debut)} ${_heure(r.debut)}',
                style: const TextStyle(color: Color(0xFFFDE8DF), fontSize: 11.5)),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('Préparation', style: TextStyle(color: Color(0xFFFDE8DF), fontSize: 11.5)),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: prep,
                      minHeight: 6,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      valueColor: const AlwaysStoppedAnimation(Color(0xFFF3B84C)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text('${(prep * 100).round()} %', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Carte d'une réservation dans la liste du jour
// -----------------------------------------------------------------------------

class _CarteReservation extends StatelessWidget {
  final ReservationAtelier r;
  final VoidCallback onTap;
  const _CarteReservation({required this.r, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return PressionAnimee(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 10, offset: Offset(0, 3))],
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 6,
                decoration: BoxDecoration(
                  color: r.formule.couleur,
                  borderRadius: const BorderRadius.horizontal(left: Radius.circular(18)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(_heure(r.debut), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.primary)),
                    Text(_heure(r.fin), style: const TextStyle(fontSize: 11.5, color: AppColors.onSurfaceVariant)),
                  ],
                ),
              ),
              const VerticalDivider(width: 18, indent: 12, endIndent: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(r.client, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primary)),
                          ),
                          _Pastille(texte: r.statut.libelle, couleur: r.statut.couleur),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text('${r.formule.nom} · ${r.participantsTexte}', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.inventory_2_outlined, size: 13, color: r.avancementPreparation == 1 ? AppColors.emeraldSuccess : AppColors.outline),
                          const SizedBox(width: 3),
                          Text('${(r.avancementPreparation * 100).round()} %', style: const TextStyle(fontSize: 11.5, color: AppColors.onSurfaceVariant)),
                          const SizedBox(width: 10),
                          Icon(Icons.receipt_long, size: 13, color: r.estSolde ? AppColors.emeraldSuccess : AppColors.outline),
                          const SizedBox(width: 3),
                          Text(r.estSolde ? 'Soldé' : 'Reste ${_fcfa(r.resteAPayer)}', style: const TextStyle(fontSize: 11.5, color: AppColors.onSurfaceVariant)),
                          if (r.rappels.isNotEmpty) ...[
                            const SizedBox(width: 10),
                            const Icon(Icons.alarm, size: 13, color: AppColors.secondary),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.outline),
              const SizedBox(width: 6),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pastille extends StatelessWidget {
  final String texte;
  final Color couleur;
  const _Pastille({required this.texte, required this.couleur});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: couleur.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(8)),
        child: Text(texte, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: couleur)),
      );
}

// =============================================================================
// FORMULAIRE : NOUVELLE RÉSERVATION / MODIFICATION
// =============================================================================

Future<ReservationAtelier?> ouvrirFormulaireReservation(BuildContext context, AppState s,
    {ReservationAtelier? existante, DateTime? dateInitiale}) {
  return showModalBottomSheet<ReservationAtelier>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFFF7F2ED),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => _FormulaireReservation(s: s, existante: existante, dateInitiale: dateInitiale),
  );
}

class _FormulaireReservation extends StatefulWidget {
  final AppState s;
  final ReservationAtelier? existante;
  final DateTime? dateInitiale;
  const _FormulaireReservation({required this.s, this.existante, this.dateInitiale});

  @override
  State<_FormulaireReservation> createState() => _FormulaireReservationState();
}

class _FormulaireReservationState extends State<_FormulaireReservation> {
  final _cle = GlobalKey<FormState>();
  late final _client = TextEditingController(text: widget.existante?.client ?? '');
  late final _tel = TextEditingController(text: widget.existante?.telephone ?? '');
  late final _lieu = TextEditingController(text: widget.existante?.lieu ?? 'Atelier J.COCO · Grand-Bassam');
  late final _notes = TextEditingController(text: widget.existante?.notes ?? '');
  late final _acompte = TextEditingController(text: (widget.existante?.acompte ?? 0) == 0 ? '' : '${widget.existante!.acompte}');
  late DateTime _date;
  late TimeOfDay _heure;
  late int _adultes = widget.existante?.adultes ?? 2;
  late int _enfants = widget.existante?.enfants ?? 0;
  late FormuleAtelier _formule = widget.existante?.formule ?? CatalogueFormules.tampons;
  late String _source = widget.existante?.source ?? 'WhatsApp';
  late Set<Rappel> _rappels = {...?widget.existante?.rappels} ;

  @override
  void initState() {
    super.initState();
    final base = widget.existante?.debut ?? widget.dateInitiale ?? DateTime.now();
    _date = DateTime(base.year, base.month, base.day);
    _heure = widget.existante != null ? TimeOfDay.fromDateTime(base) : const TimeOfDay(hour: 10, minute: 0);
    if (widget.existante == null) _rappels = {Rappel.veilleAuSoir, Rappel.deuxHeuresAvant};
  }

  @override
  void dispose() {
    for (final c in [_client, _tel, _lieu, _notes, _acompte]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _choisirDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
      locale: const Locale('fr', 'FR'),
      helpText: 'Date de l’atelier',
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _choisirHeure() async {
    final h = await showTimePicker(context: context, initialTime: _heure, helpText: 'Heure de début');
    if (h != null) setState(() => _heure = h);
  }

  Future<void> _valider() async {
    if (!_cle.currentState!.validate()) return;
    final debut = DateTime(_date.year, _date.month, _date.day, _heure.hour, _heure.minute);
    final r = widget.existante ??
        ReservationAtelier(
          id: widget.s.nouvelIdReservation(),
          client: '',
          telephone: '',
          debut: debut,
          adultes: _adultes,
          formule: _formule,
        );
    r
      ..client = _client.text.trim()
      ..telephone = _tel.text.trim()
      ..debut = debut
      ..adultes = _adultes
      ..enfants = _enfants
      ..formule = _formule
      ..lieu = _lieu.text.trim()
      ..notes = _notes.text.trim()
      ..source = _source
      ..rappels = _rappels
      ..acompte = int.tryParse(_acompte.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
    final messenger = Navigator.of(context);
    if (_rappels.isNotEmpty) await RappelsService.demanderAutorisation();
    final n = await widget.s.enregistrerReservation(r);
    if (!mounted) return;
    messenger.pop(r);
    afficherNotification(
      context,
      widget.existante == null
          ? 'Atelier ajouté · ${n == 0 ? 'aucun rappel à venir' : '$n rappel${n > 1 ? 's' : ''} programmé${n > 1 ? 's' : ''}'}'
          : 'Atelier mis à jour',
    );
  }

  int? get _prixNegocie => widget.existante?.prixParPersonneNegocie;
  int get _total => _prixNegocie != null ? _prixNegocie! * (_adultes + _enfants) : TarifAtelier.total(adultes: _adultes, enfants: _enfants);

  /// Compteur − / + ; il reste toujours au moins une personne au total.
  Widget _compteur(IconData icone, String nom, int prix, int valeur, ValueChanged<int> changer) => Row(
        children: [
          iconeChamp(icone),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nom, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary)),
                Text('${_fcfa(_prixNegocie ?? prix)} / pers.', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Retirer : $nom',
            onPressed: valeur > 0 && _adultes + _enfants > 1 ? () => setState(() => changer(valeur - 1)) : null,
            icon: const Icon(Icons.remove_circle_outline),
            color: AppColors.secondary,
          ),
          SizedBox(
            width: 30,
            child: Text('$valeur', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.primary)),
          ),
          IconButton(
            tooltip: 'Ajouter : $nom',
            onPressed: () => setState(() => changer(valeur + 1)),
            icon: const Icon(Icons.add_circle_outline),
            color: AppColors.secondary,
          ),
        ],
      );

  Widget _titreSection(String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(t, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.7, color: AppColors.onSurfaceVariant)),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.92,
        maxChildSize: 0.96,
        minChildSize: 0.5,
        builder: (ctx, scroll) => Form(
          key: _cle,
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(13)),
                    child: const Icon(Icons.palette, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(widget.existante == null ? 'Nouvel atelier client' : 'Modifier l’atelier',
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.primary)),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),

              _titreSection('CLIENT'),
              TextFormField(
                controller: _client,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: 'Nom du client ou du groupe', prefixIcon: iconeChamp(Icons.person_outline)),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Nom requis' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _tel,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: 'WhatsApp / téléphone', hintText: '07 88 44 22 10', prefixIcon: iconeChamp(Icons.chat_outlined)),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['WhatsApp', 'Site vitrine', 'Instagram', 'Sur place'].map((src) {
                  final sel = src == _source;
                  return ChoiceChip(
                    label: Text(src),
                    selected: sel,
                    onSelected: (_) => setState(() => _source = src),
                    selectedColor: AppColors.secondary,
                    labelStyle: TextStyle(color: sel ? Colors.white : AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12),
                    showCheckmark: false,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  );
                }).toList(),
              ),

              _titreSection('FORMULE'),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text('Toutes les formules : ${TarifAtelier.dureeTexte} · ${_fcfa(TarifAtelier.adulte)} par adulte, ${_fcfa(TarifAtelier.enfant)} par enfant',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primary)),
              ),
              ...CatalogueFormules.toutes.map((f) {
                final sel = f.id == _formule.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: PressionAnimee(
                    onTap: () => setState(() => _formule = f),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: sel ? f.couleur.withValues(alpha: 0.1) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: sel ? f.couleur : const Color(0xFFE9DED5), width: sel ? 1.8 : 1.2),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(radius: 18, backgroundColor: f.couleur, child: Icon(f.icone, color: Colors.white, size: 18)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(f.nom, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.primary)),
                                Text(f.description, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                              ],
                            ),
                          ),
                          if (sel) Icon(Icons.check_circle, color: f.couleur),
                        ],
                      ),
                    ),
                  ),
                );
              }),

              _titreSection('DATE, HEURE & PARTICIPANTS'),
              Row(
                children: [
                  Expanded(
                    child: _BoutonChoix(icone: Icons.event, texte: DateFormat('EEE d MMM', 'fr_FR').format(_date), onTap: _choisirDate),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _BoutonChoix(icone: Icons.schedule, texte: _heure.format(context), onTap: _choisirHeure),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE9DED5))),
                child: Column(
                  children: [
                    _compteur(Icons.person_outline, 'Adultes', TarifAtelier.adulte, _adultes, (v) => _adultes = v),
                    const Divider(height: 8, indent: 12, endIndent: 12),
                    _compteur(Icons.child_care, 'Enfants', TarifAtelier.enfant, _enfants, (v) => _enfants = v),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(controller: _lieu, decoration: InputDecoration(labelText: 'Lieu', prefixIcon: iconeChamp(Icons.place_outlined))),

              _titreSection('RAPPELS SUR LE TÉLÉPHONE'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: Rappel.values.map((rp) {
                  final sel = _rappels.contains(rp);
                  return FilterChip(
                    avatar: Icon(Icons.alarm, size: 16, color: sel ? Colors.white : AppColors.secondary),
                    label: Text(rp.libelle),
                    selected: sel,
                    onSelected: (v) => setState(() => v ? _rappels.add(rp) : _rappels.remove(rp)),
                    selectedColor: AppColors.secondary,
                    showCheckmark: false,
                    labelStyle: TextStyle(color: sel ? Colors.white : AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  );
                }).toList(),
              ),

              _titreSection('ACOMPTE & NOTES'),
              TextFormField(
                controller: _acompte,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: 'Acompte reçu (FCFA)', hintText: '0', prefixIcon: iconeChamp(Icons.payments_outlined)),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _notes,
                maxLines: 3,
                decoration: InputDecoration(labelText: 'Notes (âges, langue, demandes…)', alignLabelWithHint: true, prefixIcon: iconeChamp(Icons.notes)),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.secondary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)),
                child: Row(
                  children: [
                    const Icon(Icons.calculate_outlined, color: AppColors.secondary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('Total estimé : ${_fcfa(_total)}\n${ReservationAtelier.decrireParticipants(_adultes, _enfants)}',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary, fontSize: 12.5)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _valider,
                  icon: const Icon(Icons.event_available),
                  label: Text(widget.existante == null ? 'AJOUTER AU CALENDRIER' : 'ENREGISTRER', style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.6)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BoutonChoix extends StatelessWidget {
  final IconData icone;
  final String texte;
  final VoidCallback onTap;
  const _BoutonChoix({required this.icone, required this.texte, required this.onTap});

  @override
  Widget build(BuildContext context) => PressionAnimee(
        onTap: onTap,
        child: Container(
          height: 56,
          padding: const EdgeInsets.only(right: 10),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE9DED5))),
          child: Row(
            children: [
              iconeChamp(icone),
              Expanded(child: Text(texte, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary))),
            ],
          ),
        ),
      );
}

// =============================================================================
// FICHE : DÉTAIL, MATÉRIEL, RAPPELS, FACTURE
// =============================================================================

Future<void> ouvrirFicheReservation(BuildContext context, AppState s, ReservationAtelier r) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFFF7F2ED),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => ListenableBuilder(
      listenable: s,
      builder: (ctx, _) => _FicheReservation(s: s, r: r),
    ),
  );
}

class _FicheReservation extends StatefulWidget {
  final AppState s;
  final ReservationAtelier r;
  const _FicheReservation({required this.s, required this.r});

  @override
  State<_FicheReservation> createState() => _FicheReservationState();
}

class _FicheReservationState extends State<_FicheReservation> {
  int _onglet = 0;
  ReservationAtelier get r => widget.r;
  AppState get s => widget.s;

  void _maj() => s.majReservation(r);

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      maxChildSize: 0.96,
      minChildSize: 0.5,
      builder: (ctx, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 12),
          // En-tête
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [r.formule.couleur, Color.lerp(r.formule.couleur, Colors.black, 0.35)!]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(backgroundColor: Colors.white24, child: Icon(r.formule.icone, color: Colors.white)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.client, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                          Text(r.formule.nom, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                      child: Text(r.statut.libelle, style: TextStyle(color: r.statut.couleur, fontWeight: FontWeight.w900, fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    _infoBlanche(Icons.event, _jourLong(r.debut)),
                    _infoBlanche(Icons.schedule, '${_heure(r.debut)} – ${_heure(r.fin)}'),
                    _infoBlanche(Icons.groups, r.participantsTexte),
                    _infoBlanche(Icons.place, r.lieu),
                    _infoBlanche(Icons.input, 'Via ${r.source}'),
                    ListenableBuilder(
                      listenable: AgendaService.instance,
                      builder: (context, _) => AgendaService.instance.contient(r)
                          ? _infoBlanche(Icons.event_available, AgendaService.instance.agenda!.google ? 'Dans Google Agenda' : 'Dans le calendrier')
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Actions rapides
          Row(
            children: [
              Expanded(
                child: _Action(
                  icone: Icons.chat,
                  texte: 'WhatsApp',
                  couleur: const Color(0xFF25D366),
                  onTap: () => WhatsAppService.ouvrirConversation(r.telephone,
                      message: 'Bonjour ${r.client}, ici J.COCO Atelier Batik. Nous vous confirmons votre atelier « ${r.formule.nom} » le ${_jourLong(r.debut)} à ${_heure(r.debut)}. À très bientôt à Grand-Bassam !'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Action(
                  icone: Icons.edit_calendar,
                  texte: 'Modifier',
                  couleur: AppColors.primary,
                  onTap: () async {
                    Navigator.pop(context);
                    await ouvrirFormulaireReservation(context, s, existante: r);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Action(
                  icone: Icons.notifications_active_outlined,
                  texte: 'Tester rappel',
                  couleur: AppColors.secondary,
                  onTap: () async {
                    await RappelsService.demanderAutorisation();
                    await RappelsService.testerMaintenant(r);
                    if (context.mounted) afficherNotification(context, 'Notification de test envoyée');
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Onglets
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: const Color(0xFFEAE2DA), borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: List.generate(3, (i) {
                final libelles = ['Préparation', 'Rappels', 'Facture'];
                final sel = i == _onglet;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _onglet = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: sel ? Colors.white : Colors.transparent,
                        borderRadius: BorderRadius.circular(11),
                        boxShadow: sel ? const [BoxShadow(color: Color(0x14000000), blurRadius: 6)] : null,
                      ),
                      child: Text(libelles[i], textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: sel ? AppColors.secondary : AppColors.onSurfaceVariant)),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: KeyedSubtree(
              key: ValueKey(_onglet),
              child: switch (_onglet) {
                0 => _preparation(),
                1 => _rappels(),
                _ => _facture(),
              },
            ),
          ),
          const SizedBox(height: 16),
          _statutActions(),
        ],
      ),
    );
  }

  Widget _infoBlanche(IconData i, String t) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(i, size: 14, color: Colors.white70),
          const SizedBox(width: 4),
          Text(t, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ],
      );

  Widget _carte({required Widget child}) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE9DED5))),
        child: child,
      );

  // ---- Préparation : matériel à cocher
  Widget _preparation() {
    final liste = r.listeMateriel;
    final prep = r.avancementPreparation;
    return _carte(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: Text('Matériel à préparer', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppColors.primary))),
              Text('${(prep * 100).round()} %', style: TextStyle(fontWeight: FontWeight.w900, color: prep == 1 ? AppColors.emeraldSuccess : AppColors.secondary)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: prep),
              duration: const Duration(milliseconds: 400),
              builder: (c, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 7,
                backgroundColor: AppColors.surfaceContainerHigh,
                valueColor: AlwaysStoppedAnimation(prep == 1 ? AppColors.emeraldSuccess : AppColors.secondary),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text('Calculé pour ${r.participantsTexte} · ${r.formule.nom}', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
          const SizedBox(height: 4),
          ...liste.map((m) {
            final ok = r.materielPrepare.contains(m);
            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                ok ? r.materielPrepare.remove(m) : r.materielPrepare.add(m);
                _maj();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: ok ? AppColors.emeraldSuccess : Colors.transparent,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: ok ? AppColors.emeraldSuccess : const Color(0xFFCFC3BA), width: 1.6),
                      ),
                      child: ok ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(m,
                          style: TextStyle(
                            fontSize: 13,
                            color: ok ? AppColors.onSurfaceVariant : AppColors.primary,
                            decoration: ok ? TextDecoration.lineThrough : null,
                            fontWeight: FontWeight.w600,
                          )),
                    ),
                  ],
                ),
              ),
            );
          }),
          if (r.notes.isNotEmpty) ...[
            const Divider(height: 22),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.sticky_note_2_outlined, size: 16, color: AppColors.secondary),
                const SizedBox(width: 8),
                Expanded(child: Text(r.notes, style: const TextStyle(fontSize: 12, color: AppColors.onSurface))),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ---- Rappels
  Widget _rappels() {
    return _carte(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Rappels programmés', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppColors.primary)),
          const SizedBox(height: 4),
          const Text('Le téléphone vous prévient, même si l’appli est fermée.', style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
          const SizedBox(height: 8),
          ...Rappel.values.map((rp) {
            final actif = r.rappels.contains(rp);
            final quand = rp.moment(r.debut);
            final passe = !quand.isAfter(DateTime.now());
            return SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: actif,
              activeThumbColor: AppColors.secondary,
              title: Text(rp.libelle, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              subtitle: Text(
                passe ? 'Moment déjà passé' : DateFormat('EEEE d MMM · HH:mm', 'fr_FR').format(quand),
                style: TextStyle(fontSize: 12, color: passe ? AppColors.outline : AppColors.onSurfaceVariant),
              ),
              secondary: Icon(Icons.alarm, color: actif && !passe ? AppColors.secondary : AppColors.outline),
              onChanged: (v) async {
                v ? r.rappels.add(rp) : r.rappels.remove(rp);
                _maj();
                if (v) await RappelsService.demanderAutorisation();
                await RappelsService.programmer(r);
              },
            );
          }),
        ],
      ),
    );
  }

  // ---- Facture
  Widget _facture() {
    Widget ligne(String l, String v, {bool gras = false, Color? couleur}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(child: Text(l, style: TextStyle(fontSize: 12.5, fontWeight: gras ? FontWeight.w800 : FontWeight.w500, color: AppColors.onSurface))),
              Text(v, style: TextStyle(fontSize: gras ? 15 : 12.5, fontWeight: gras ? FontWeight.w900 : FontWeight.w700, color: couleur ?? AppColors.primary)),
            ],
          ),
        );

    return _carte(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const JcocoLogo(taille: 30),
              const SizedBox(width: 8),
              const Expanded(child: Text('Facture atelier', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: AppColors.primary))),
              Text(r.numeroFacture, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.secondary)),
            ],
          ),
          const Divider(height: 20),
          Text(r.formule.nom, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.onSurface)),
          for (final l in r.lignesAtelier) ligne('${l.quantite} ${l.libelle} × ${_fcfa(l.prix)}', _fcfa(l.quantite * l.prix)),
          ...r.supplements.asMap().entries.map((e) => Row(
                children: [
                  Expanded(child: ligne(e.value.libelle, _fcfa(e.value.montant))),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close, size: 16, color: AppColors.outline),
                    onPressed: () {
                      r.supplements.removeAt(e.key);
                      _maj();
                    },
                  ),
                ],
              )),
          TextButton.icon(
            onPressed: _ajouterSupplement,
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Ajouter un supplément (pagne, transport…)'),
            style: TextButton.styleFrom(foregroundColor: AppColors.secondary, padding: EdgeInsets.zero),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Remise', style: TextStyle(fontSize: 12.5)),
              const SizedBox(width: 4),
              ...[0, 10, 20].map((p) => Padding(
                    padding: EdgeInsets.zero,
                    child: ChoiceChip(
                      label: Text(p == 0 ? 'Aucune' : '-$p %'),
                      selected: r.remisePourcent == p,
                      onSelected: (_) {
                        r.remisePourcent = p;
                        _maj();
                      },
                      selectedColor: AppColors.primary,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: r.remisePourcent == p ? Colors.white : AppColors.primary),
                    ),
                  )),
            ],
          ),
          if (r.montantRemise > 0) ligne('Remise ${r.remisePourcent} %', '- ${_fcfa(r.montantRemise)}', couleur: AppColors.emeraldSuccess),
          const Divider(height: 20),
          ligne('TOTAL', _fcfa(r.total), gras: true),
          if (r.acompte > 0) ligne('Acompte reçu', '- ${_fcfa(r.acompte)}', couleur: AppColors.emeraldSuccess),
          if (r.montantEncaisse > 0) ligne('Encaissé (${r.modePaiement ?? '—'})', '- ${_fcfa(r.montantEncaisse)}', couleur: AppColors.emeraldSuccess),
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: r.estSolde ? AppColors.emeraldSuccess.withValues(alpha: 0.1) : AppColors.secondary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(r.estSolde ? Icons.verified : Icons.hourglass_bottom, color: r.estSolde ? AppColors.emeraldSuccess : AppColors.secondary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(r.estSolde ? 'Facture soldée' : 'Reste à payer',
                      style: TextStyle(fontWeight: FontWeight.w800, color: r.estSolde ? AppColors.emeraldSuccess : AppColors.secondary)),
                ),
                Text(_fcfa(r.resteAPayer), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: r.estSolde ? AppColors.emeraldSuccess : AppColors.secondary)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (!r.estSolde)
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emeraldSuccess,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _encaisser,
                    icon: const Icon(Icons.payments, size: 18),
                    label: const Text('Encaisser', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              if (!r.estSolde) const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF128C7E),
                    side: const BorderSide(color: Color(0xFF25D366), width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _envoyerFacture,
                  icon: const Icon(Icons.send, size: 18),
                  label: const Text('Envoyer facture', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _ajouterSupplement() async {
    final libelle = TextEditingController();
    final montant = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Supplément', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.primary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: libelle, decoration: const InputDecoration(labelText: 'Libellé', hintText: 'Pagne 4 yards, transport…')),
            const SizedBox(height: 10),
            TextField(controller: montant, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Montant (FCFA)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
    final m = int.tryParse(montant.text.replaceAll(RegExp(r'\D'), ''));
    if (ok == true && libelle.text.trim().isNotEmpty && m != null && m > 0) {
      r.supplements.add(LigneFacture(libelle.text.trim(), m));
      _maj();
    }
  }

  Future<void> _encaisser() async {
    final mode = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Encaisser ${_fcfa(r.resteAPayer)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.primary)),
              const SizedBox(height: 12),
              for (final m in const [
                ('Espèces', Icons.money, Color(0xFF059669)),
                ('Wave', Icons.waves, Color(0xFF1DC3F0)),
                ('Orange Money', Icons.phone_iphone, Color(0xFFFF7900)),
                ('Moov Money', Icons.wifi, Color(0xFF031636)),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFE9DED5))),
                    leading: CircleAvatar(backgroundColor: m.$3, child: Icon(m.$2, color: Colors.white, size: 18)),
                    title: Text(m.$1, style: const TextStyle(fontWeight: FontWeight.w800)),
                    onTap: () => Navigator.pop(c, m.$1),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (mode == null) return;
    r
      ..montantEncaisse += r.resteAPayer
      ..modePaiement = mode;
    _maj();
    if (mounted) afficherNotification(context, 'Paiement reçu · facture ${r.numeroFacture} soldée');
  }

  Future<void> _envoyerFacture() async {
    final lignes = StringBuffer()
      ..writeln('★ J.COCO ATELIER BATIK ★')
      ..writeln('Facture ${r.numeroFacture}')
      ..writeln('Client : ${r.client}')
      ..writeln('Atelier : ${r.formule.nom}')
      ..writeln('Date : ${_jourLong(r.debut)} à ${_heure(r.debut)}')
      ..writeln();
    for (final l in r.lignesAtelier) {
      lignes.writeln('${l.quantite} ${l.libelle} × ${_fcfa(l.prix)} = ${_fcfa(l.quantite * l.prix)}');
    }
    for (final sup in r.supplements) {
      lignes.writeln('${sup.libelle} : ${_fcfa(sup.montant)}');
    }
    if (r.montantRemise > 0) lignes.writeln('Remise ${r.remisePourcent} % : - ${_fcfa(r.montantRemise)}');
    lignes
      ..writeln()
      ..writeln('TOTAL : ${_fcfa(r.total)}');
    if (r.dejaPaye > 0) lignes.writeln('Déjà payé : ${_fcfa(r.dejaPaye)}');
    lignes
      ..writeln(r.estSolde ? 'Statut : SOLDÉE ✅' : 'Reste à payer : ${_fcfa(r.resteAPayer)}')
      ..writeln()
      ..writeln('Merci pour votre confiance ! L’art du batik, l’âme de nos cultures.');
    final ok = await WhatsAppService.ouvrirConversation(r.telephone, message: lignes.toString());
    if (!ok && mounted) afficherNotification(context, 'Numéro WhatsApp du client invalide', erreur: true);
  }

  // ---- Changement de statut
  Widget _statutActions() {
    Widget bouton(String t, IconData i, Color c, StatutReservation st) => Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: c,
              side: BorderSide(color: c.withValues(alpha: 0.6)),
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              r.statut = st;
              _maj();
              await RappelsService.programmer(r);
              if (mounted) afficherNotification(context, 'Atelier : ${st.libelle.toLowerCase()}');
            },
            icon: Icon(i, size: 17),
            label: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
          ),
        );

    return Column(
      children: [
        Row(
          children: [
            if (r.statut == StatutReservation.demandee) bouton('Confirmer', Icons.check_circle_outline, AppColors.emeraldSuccess, StatutReservation.confirmee),
            if (r.statut == StatutReservation.confirmee) bouton('Marquer terminé', Icons.flag_outlined, const Color(0xFF283593), StatutReservation.terminee),
            if (r.statut == StatutReservation.annulee || r.statut == StatutReservation.terminee)
              bouton('Réactiver', Icons.refresh, AppColors.secondary, StatutReservation.confirmee),
            const SizedBox(width: 8),
            if (r.statut != StatutReservation.annulee) bouton('Annuler', Icons.event_busy, AppColors.error, StatutReservation.annulee),
          ],
        ),
        TextButton.icon(
          onPressed: () async {
            final confirmer = await showDialog<bool>(
              context: context,
              builder: (d) => AlertDialog(
                title: const Text('Supprimer cet atelier ?'),
                content: Text('La réservation de ${r.client} et ses rappels seront supprimés${AgendaService.instance.contient(r) ? ', y compris dans le calendrier' : ''}.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Garder')),
                  TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Supprimer', style: TextStyle(color: AppColors.error))),
                ],
              ),
            );
            if (confirmer == true) {
              await s.supprimerReservation(r);
              if (mounted) {
                Navigator.pop(context);
                afficherNotification(context, 'Atelier supprimé');
              }
            }
          },
          icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.outline),
          label: const Text('Supprimer la réservation', style: TextStyle(color: AppColors.outline, fontSize: 12)),
        ),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  final IconData icone;
  final String texte;
  final Color couleur;
  final VoidCallback onTap;
  const _Action({required this.icone, required this.texte, required this.couleur, required this.onTap});

  @override
  Widget build(BuildContext context) => PressionAnimee(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE9DED5))),
          child: Column(
            children: [
              Icon(icone, color: couleur, size: 20),
              const SizedBox(height: 4),
              Text(texte, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
            ],
          ),
        ),
      );
}
