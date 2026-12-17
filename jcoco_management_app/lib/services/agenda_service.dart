import 'dart:convert';

import 'package:device_calendar_plus/device_calendar_plus.dart';
import 'package:flutter/foundation.dart';

import '../models/reservation_atelier.dart';
import 'app_state.dart';
import 'compte_service.dart';

/// Calendrier du téléphone dans lequel on peut écrire.
class AgendaInfo {
  final String id;
  final String nom;
  final String compte;
  final bool google;
  const AgendaInfo({required this.id, required this.nom, this.compte = '', this.google = false});
}

/// Ce qui est écrit dans le calendrier pour une réservation.
/// Le téléphone et les notes du client n'y figurent jamais : un calendrier peut être partagé.
class EvenementAtelier {
  static const prefixeTitre = '🎨 Atelier J.COCO';

  final String titre, lieu, description, marque;
  final DateTime debut, fin;
  const EvenementAtelier({
    required this.titre,
    required this.debut,
    required this.fin,
    required this.lieu,
    required this.description,
    required this.marque,
  });

  factory EvenementAtelier.depuis(ReservationAtelier r, String marque) {
    final aConfirmer = r.statut == StatutReservation.demandee;
    return EvenementAtelier(
      titre: '$prefixeTitre : ${r.client} (${r.participantsTexte})${aConfirmer ? ' · à confirmer' : ''}',
      debut: r.debut,
      fin: r.fin,
      lieu: r.lieu,
      description: '${r.formule.nom}\n${r.participantsTexte} · ${r.statut.libelle}\n\n'
          'Géré par JCOCO APP : modifiez la réservation dans l’application.\n$marque',
      marque: marque,
    );
  }

  /// Change dès qu'une information visible dans le calendrier change.
  String get signature => [titre, debut.millisecondsSinceEpoch, fin.millisecondsSinceEpoch, lieu, description].join('|');
}

/// Accès au calendrier du téléphone. Abstrait pour pouvoir tester sans téléphone.
abstract class AgendaAppareil {
  Future<bool> demanderAcces();
  Future<void> ouvrirReglages();
  Future<List<AgendaInfo>> agendas();
  Future<String> creer(String agendaId, EvenementAtelier e);

  /// Retrouve un événement de l'appli : par son identifiant, sinon par sa marque.
  Future<String?> trouver(String agendaId, {String? evenementId, required String marque});
  Future<void> modifier(String evenementId, EvenementAtelier e);
  Future<void> supprimer(String evenementId);
}

class AgendaTelephone implements AgendaAppareil {
  final _plugin = DeviceCalendar.instance;

  @override
  Future<bool> demanderAcces() async => await _plugin.requestPermissions() == CalendarPermissionStatus.granted;

  @override
  Future<void> ouvrirReglages() => _plugin.openAppSettings();

  @override
  Future<List<AgendaInfo>> agendas() async {
    final liste = [
      for (final c in await _plugin.listCalendars())
        if (!c.readOnly && !c.hidden)
          AgendaInfo(
            id: c.id,
            nom: c.name,
            compte: c.accountName ?? '',
            google: c.accountType == 'com.google' || (c.accountName ?? '').toLowerCase().contains('gmail'),
          ),
    ];
    // Les calendriers Google d'abord.
    return [...liste.where((a) => a.google), ...liste.where((a) => !a.google)];
  }

  @override
  Future<String> creer(String agendaId, EvenementAtelier e) => _plugin.createEvent(
        calendarId: agendaId,
        title: e.titre,
        startDate: e.debut,
        endDate: e.fin,
        location: e.lieu,
        description: e.description,
        reminders: const [], // les rappels restent gérés par l'appli
      );

  @override
  Future<String?> trouver(String agendaId, {String? evenementId, required String marque}) async {
    bool marqueParNous(Event e) => e.calendarId == agendaId && (e.description ?? '').contains(marque);
    if (evenementId != null) {
      final e = await _plugin.getEvent(evenementId);
      if (e != null && (marqueParNous(e) || (e.calendarId == agendaId && e.title.startsWith(EvenementAtelier.prefixeTitre)))) {
        return e.instanceId;
      }
    }
    final jour = DateTime.now();
    final proches = await _plugin.listEvents(
      jour.subtract(const Duration(days: 60)),
      jour.add(const Duration(days: 730)),
      calendarIds: [agendaId],
    );
    for (final e in proches) {
      if (marqueParNous(e)) return e.instanceId;
    }
    return null;
  }

  @override
  Future<void> modifier(String evenementId, EvenementAtelier e) => _plugin.updateEvent(
        instanceId: evenementId,
        title: e.titre,
        startDate: e.debut,
        endDate: e.fin,
        location: Patch.set(e.lieu),
        description: Patch.set(e.description),
      );

  @override
  Future<void> supprimer(String evenementId) => _plugin.deleteEvent(instanceId: evenementId);
}

class _Lien {
  final String evenement, marque, signature;
  const _Lien(this.evenement, this.marque, this.signature);
  Map<String, String> versJson() => {'e': evenement, 'm': marque, 's': signature};
  static _Lien depuisJson(Map<String, dynamic> j) => _Lien(j['e'] as String, j['m'] as String, j['s'] as String);
}

/// Copie les ateliers clients dans un calendrier du téléphone (Google Agenda…).
///
/// Sens unique : l'appli commande, le calendrier n'est qu'une copie. Seuls les
/// événements créés par l'appli sont modifiés ou supprimés. Les réglages restent
/// sur ce téléphone (coffre sécurisé), hors du fichier de sauvegarde.
class AgendaService extends ChangeNotifier {
  AgendaService({
    AgendaAppareil? appareil,
    CoffreSecurise? coffre,
    List<ReservationAtelier> Function()? reservations,
    Future<String?> Function()? identite,
  })  : appareil = appareil ?? AgendaTelephone(),
        _coffre = coffre ?? CoffreTelephone(),
        _reservations = reservations ?? (() => AppState.instance.reservations),
        _identite = identite ?? (() => AppState.instance.identiteAtelier());

  static final AgendaService instance = AgendaService();

  static const _kAgenda = 'agenda.choisi';
  static const _kLiens = 'agenda.liens';

  final AgendaAppareil appareil;
  final CoffreSecurise _coffre;
  final List<ReservationAtelier> Function() _reservations;
  final Future<String?> Function() _identite;

  AgendaInfo? agenda;
  final Map<String, _Lien> _liens = {};

  /// Vrai si la dernière mise à jour a échoué (accès retiré, calendrier supprimé…).
  bool enErreur = false;

  bool get actif => agenda != null;
  bool contient(ReservationAtelier r) => actif && _liens.containsKey(r.id);
  int get nombreCopies => _liens.length;

  static bool get disponible =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  // Les écritures passent une par une, pour ne jamais créer deux fois le même atelier.
  Future<void> _file = Future.value();
  Future<void> _aLaSuite(Future<void> Function() action) => _file = _file.then((_) async {
        try {
          await action();
          enErreur = false;
        } catch (e) {
          enErreur = true;
          debugPrint('Calendrier : $e');
        }
        notifyListeners();
      });

  /// Recharge les réglages puis met le calendrier à jour (au démarrage).
  Future<void> demarrer() async {
    if (!disponible) return;
    try {
      final choisi = await _coffre.lire(_kAgenda);
      if (choisi == null) return;
      final j = jsonDecode(choisi) as Map<String, dynamic>;
      await _chargerLiens();
      agenda = AgendaInfo(id: j['id'] as String, nom: j['nom'] as String, compte: j['compte'] as String, google: j['google'] == true);
    } catch (e) {
      debugPrint('Calendrier : réglages illisibles : $e');
      return;
    }
    await toutSynchroniser();
  }

  Future<void> _chargerLiens() async {
    final brut = await _coffre.lire(_kLiens);
    _liens.clear();
    if (brut == null) return;
    (jsonDecode(brut) as Map<String, dynamic>).forEach((id, l) => _liens[id] = _Lien.depuisJson(l as Map<String, dynamic>));
  }

  Future<void> _sauverLiens() => _coffre.ecrire(_kLiens, jsonEncode(_liens.map((id, l) => MapEntry(id, l.versJson()))));

  /// Ateliers qui doivent figurer dans le calendrier au moment de l'activation.
  static bool aVenir(ReservationAtelier r) =>
      r.fin.isAfter(DateTime.now()) && r.statut != StatutReservation.annulee && r.statut != StatutReservation.terminee;

  /// Active la copie vers [choix]. En cas de changement, l'ancien calendrier est nettoyé.
  Future<void> activer(AgendaInfo choix) async {
    if (agenda != null && agenda!.id != choix.id) {
      await _aLaSuite(_retirerTout);
      if (enErreur) return; // sinon les anciens événements resteraient sans suivi
    }
    if (agenda == null) await _chargerLiens();
    agenda = choix;
    await _coffre.ecrire(_kAgenda, jsonEncode({'id': choix.id, 'nom': choix.nom, 'compte': choix.compte, 'google': choix.google}));
    await toutSynchroniser(verifier: true);
  }

  /// Arrête la copie. Si le retrait des événements échoue, la copie reste active.
  Future<void> desactiver({required bool retirerEvenements}) async {
    if (retirerEvenements) {
      await _aLaSuite(_retirerTout);
      if (enErreur) return;
    }
    agenda = null;
    enErreur = false;
    await _coffre.supprimer(_kAgenda);
    notifyListeners();
  }

  /// À appeler après tout ajout, changement ou suppression d'une réservation.
  Future<void> synchroniser(ReservationAtelier r) async {
    if (!actif) return;
    await _aLaSuite(() async {
      if (_reservations().any((x) => x.id == r.id)) {
        await _ecrire(r);
      } else {
        await _retirer(r.id);
      }
    });
  }

  /// Remet le calendrier en accord avec l'appli. [verifier] contrôle aussi que
  /// chaque événement existe encore et recrée ceux effacés à la main.
  Future<void> toutSynchroniser({bool verifier = false}) async {
    if (!actif) return;
    await _aLaSuite(() async {
      final toutes = List.of(_reservations());
      final ids = {for (final r in toutes) r.id};
      for (final id in List.of(_liens.keys)) {
        if (!ids.contains(id)) await _retirer(id);
      }
      for (final r in toutes) {
        if (_liens.containsKey(r.id) || aVenir(r)) await _ecrire(r, verifier: verifier && aVenir(r));
      }
    });
  }

  Future<void> _ecrire(ReservationAtelier r, {bool verifier = false}) async {
    final cible = agenda;
    if (cible == null) return;
    if (r.statut == StatutReservation.annulee) return _retirer(r.id);
    final atelier = await _identite();
    if (atelier == null) return; // données de démonstration : rien à copier
    final e = EvenementAtelier.depuis(r, 'Réf. $atelier-${r.id}.');
    final lien = _liens[r.id];
    if (lien != null && lien.signature == e.signature && !verifier) return;

    final existant = await appareil.trouver(cible.id, evenementId: lien?.evenement, marque: lien?.marque ?? e.marque);
    if (existant == null) {
      _liens[r.id] = _Lien(await appareil.creer(cible.id, e), e.marque, e.signature);
    } else {
      if (lien?.signature != e.signature) await appareil.modifier(existant, e);
      _liens[r.id] = _Lien(existant, e.marque, e.signature);
    }
    await _sauverLiens();
  }

  Future<void> _retirer(String reservationId) async {
    final lien = _liens[reservationId];
    final cible = agenda;
    if (lien == null || cible == null) return;
    final existant = await appareil.trouver(cible.id, evenementId: lien.evenement, marque: lien.marque);
    if (existant != null) await appareil.supprimer(existant);
    _liens.remove(reservationId);
    await _sauverLiens();
  }

  Future<void> _retirerTout() async {
    for (final id in List.of(_liens.keys)) {
      await _retirer(id);
    }
  }
}
