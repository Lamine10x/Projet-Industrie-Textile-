import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/constants/app_colors.dart';
import '../services/agenda_service.dart';
import '../services/app_state.dart';
import '../widgets/jcoco_visuels.dart';

/// Feuille « Google Agenda » ouverte depuis le menu profil.
Future<void> ouvrirAgenda(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => const _FeuilleAgenda(),
  );
}

class _FeuilleAgenda extends StatefulWidget {
  const _FeuilleAgenda();

  @override
  State<_FeuilleAgenda> createState() => _FeuilleAgendaState();
}

class _FeuilleAgendaState extends State<_FeuilleAgenda> {
  final _agenda = AgendaService.instance;

  /// Calendriers proposés (null tant que l'on n'a pas demandé à choisir).
  List<AgendaInfo>? _choix;
  bool _refuse = false;
  bool _occupe = false;

  Future<void> _faire(Future<void> Function() action) async {
    setState(() => _occupe = true);
    try {
      await action();
    } catch (_) {
      if (mounted) afficherNotification(context, 'Calendrier indisponible. Réessayez.', erreur: true);
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  Future<void> _choisir() => _faire(() async {
        final ok = await _agenda.appareil.demanderAcces();
        _refuse = !ok;
        _choix = ok ? await _agenda.appareil.agendas() : null;
      });

  Future<void> _activer(AgendaInfo a) => _faire(() async {
        await _agenda.activer(a);
        _choix = null;
        if (!mounted) return;
        afficherNotification(
          context,
          _agenda.enErreur ? 'Le calendrier n’a pas pu être mis à jour.' : 'Ateliers copiés dans « ${a.nom} »',
          erreur: _agenda.enErreur,
        );
      });

  Future<void> _verifier() => _faire(() async {
        _refuse = !await _agenda.appareil.demanderAcces();
        if (!_refuse) await _agenda.toutSynchroniser(verifier: true);
      });

  Future<void> _arreter() async {
    final retirer = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Arrêter la copie ?'),
        content: const Text('Vos réservations restent dans l’application. Que faire des ateliers déjà copiés dans le calendrier ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Les laisser')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Les retirer', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (retirer == null) return;
    await _faire(() => _agenda.desactiver(retirerEvenements: retirer));
  }

  Widget _info(IconData icone, String texte, {bool alerte = false}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: alerte ? AppColors.errorContainer.withValues(alpha: 0.5) : AppColors.emeraldSuccess.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(children: [
          Icon(icone, size: 18, color: alerte ? AppColors.error : AppColors.emeraldSuccess),
          const SizedBox(width: 8),
          Expanded(child: Text(texte, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.35))),
        ]),
      );

  Widget _bouton(String texte, IconData icone, VoidCallback action) => SizedBox(
        width: double.infinity,
        height: 50,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          onPressed: _occupe ? null : action,
          icon: _occupe
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Icon(icone),
          label: Text(texte),
        ),
      );

  String _resumeAVenir() {
    final ateliers = AppState.instance.reservations.where(AgendaService.aVenir).toList()..sort((a, b) => a.debut.compareTo(b.debut));
    if (ateliers.isEmpty) return 'Aucun atelier à venir pour l’instant : les prochains seront copiés automatiquement.';
    final jour = DateFormat('d MMM', 'fr_FR');
    final noms = ateliers.take(6).map((r) => '${r.client} (${jour.format(r.debut)})').join(', ');
    return 'Seront copiés, ${ateliers.length} atelier${ateliers.length > 1 ? 's' : ''} à venir : $noms${ateliers.length > 6 ? '…' : ''}';
  }

  List<Widget> _listeAgendas(List<AgendaInfo> liste) => [
        _info(Icons.event_note, _resumeAVenir()),
        const SizedBox(height: 14),
        const Text('Choisissez le calendrier', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary)),
        if (!liste.any((a) => a.google))
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Aucun calendrier Google trouvé. Ajoutez votre compte Google dans les réglages du téléphone et activez la synchronisation de l’agenda.',
              style: TextStyle(fontSize: 12, color: AppColors.error, height: 1.35),
            ),
          ),
        for (final a in liste)
          ListTile(
            contentPadding: EdgeInsets.zero,
            enabled: !_occupe,
            leading: Icon(
              a.google ? Icons.event_available : Icons.calendar_today_outlined,
              color: a.google ? AppColors.secondary : AppColors.onSurfaceVariant,
            ),
            title: Text(a.nom, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            subtitle: Text(
              a.google ? 'Google · ${a.compte}' : (a.compte.isEmpty ? 'Sur ce téléphone' : a.compte),
              style: const TextStyle(fontSize: 12),
            ),
            trailing: const Icon(Icons.chevron_right, color: AppColors.onSurfaceVariant),
            onTap: () => _activer(a),
          ),
      ];

  List<Widget> _etatActif(AgendaInfo choisi) {
    final n = _agenda.nombreCopies, s = n > 1 ? 's' : '';
    return [
      _info(
        _agenda.enErreur ? Icons.sync_problem : Icons.check_circle,
        _agenda.enErreur
            ? 'La dernière mise à jour de « ${choisi.nom} » a échoué. Vérifiez l’accès au calendrier, puis réessayez.'
            : 'Activé · « ${choisi.nom} » · $n atelier$s copié$s',
        alerte: _agenda.enErreur,
      ),
      const SizedBox(height: 14),
      _bouton('Vérifier et mettre à jour', Icons.sync, _verifier),
      const SizedBox(height: 4),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        children: [
          TextButton(onPressed: _occupe ? null : _choisir, child: const Text('Changer de calendrier')),
          TextButton(onPressed: _occupe ? null : _arreter, child: const Text('Arrêter', style: TextStyle(color: AppColors.error))),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: _agenda,
        builder: (context, _) {
          final choisi = _agenda.agenda;
          final choix = _choix;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
                ),
                const SizedBox(height: 16),
                const Text('Google Agenda', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.primary)),
                const SizedBox(height: 6),
                const Text(
                  'Les ateliers clients sont copiés dans votre calendrier et mis à jour tout seuls. '
                  'Le nom du client, le nombre de personnes et la formule y figurent ; le téléphone et les notes restent dans l’application.',
                  style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant, height: 1.4),
                ),
                const SizedBox(height: 14),
                if (_refuse) ...[
                  _info(Icons.block, 'L’accès au calendrier est refusé. Autorisez l’agenda pour JCOCO APP dans les réglages du téléphone.', alerte: true),
                  const SizedBox(height: 10),
                  OutlinedButton(onPressed: _agenda.appareil.ouvrirReglages, child: const Text('Ouvrir les réglages')),
                  const SizedBox(height: 10),
                ],
                if (choix != null)
                  ..._listeAgendas(choix)
                else if (choisi == null)
                  _bouton('Choisir un calendrier', Icons.event_available, _choisir)
                else
                  ..._etatActif(choisi),
              ],
            ),
          );
        },
      ),
    );
  }
}
