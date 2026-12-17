import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jcoco_management_app/models/reservation_atelier.dart';
import 'package:jcoco_management_app/services/agenda_service.dart';
import 'package:jcoco_management_app/services/compte_service.dart';

class _Ev {
  final String agenda;
  EvenementAtelier? e; // null : événement personnel, étranger à l'appli
  _Ev(this.agenda, this.e);
}

/// Calendrier en mémoire.
class _FauxAgenda implements AgendaAppareil {
  final Map<String, _Ev> evenements = {};
  int _n = 0, ecritures = 0;
  bool panne = false;

  @override
  Future<bool> demanderAcces() async => true;
  @override
  Future<void> ouvrirReglages() async {}
  @override
  Future<List<AgendaInfo>> agendas() async => const [];

  @override
  Future<String> creer(String agendaId, EvenementAtelier e) async {
    await Future<void>.delayed(const Duration(milliseconds: 2));
    if (panne) throw StateError('accès retiré');
    ecritures++;
    evenements['ev${_n++}'] = _Ev(agendaId, e);
    return 'ev${_n - 1}';
  }

  @override
  Future<String?> trouver(String agendaId, {String? evenementId, required String marque}) async {
    if (panne) throw StateError('accès retiré');
    for (final x in evenements.entries) {
      if (x.value.agenda == agendaId && x.value.e?.marque == marque) return x.key;
    }
    return null;
  }

  @override
  Future<void> modifier(String id, EvenementAtelier e) async {
    ecritures++;
    evenements[id]!.e = e;
  }

  @override
  Future<void> supprimer(String id) async => evenements.remove(id);
}

void main() {
  const google = AgendaInfo(id: 'g', nom: 'Ateliers J.COCO', google: true);
  late _FauxAgenda tel;
  late CoffreMemoire coffre;
  late List<ReservationAtelier> resas;
  late AgendaService service;

  ReservationAtelier resa(String id, {int jours = 5, StatutReservation statut = StatutReservation.confirmee}) => ReservationAtelier(
        id: id,
        client: 'Famille Martin',
        telephone: '07 11 22 33 44',
        notes: 'Allergie, rappeler au 07 11 22 33 44',
        debut: DateTime.now().add(Duration(days: jours)),
        adultes: 2,
        enfants: 3,
        formule: CatalogueFormules.tampons,
        statut: statut,
      );
  AgendaService nouveau() => AgendaService(appareil: tel, coffre: coffre, reservations: () => resas, identite: () async => 'abc');
  Iterable<EvenementAtelier> copies() => tel.evenements.values.map((x) => x.e).nonNulls;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    tel = _FauxAgenda()..evenements['perso'] = _Ev('g', null);
    coffre = CoffreMemoire();
    resas = [resa('RES-1'), resa('RES-2', jours: -10), resa('RES-3', statut: StatutReservation.annulee)];
    service = nouveau();
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('désactivé par défaut : rien n’est écrit', () async {
    await service.demarrer();
    await service.synchroniser(resas.first);
    expect(copies(), isEmpty);
  });

  test('activation : seuls les ateliers à venir, sans téléphone ni notes', () async {
    await service.activer(google);
    final e = copies().single;
    expect(e.titre, contains('Famille Martin (2 adultes et 3 enfants)'));
    expect('${e.titre}${e.description}${e.lieu}', isNot(contains('07 11')));
    expect(e.fin.isAfter(e.debut), isTrue);
    expect(service.contient(resas[0]), isTrue);
    expect(service.contient(resas[1]), isFalse);
  });

  test('changement de date, annulation, réactivation et suppression', () async {
    await service.activer(google);
    final r = resas.first;
    r.debut = r.debut.add(const Duration(days: 2));
    await service.synchroniser(r);
    expect(copies().single.debut, r.debut);

    r.statut = StatutReservation.annulee;
    await service.synchroniser(r);
    expect(copies(), isEmpty);

    r.statut = StatutReservation.confirmee;
    await service.synchroniser(r);
    expect(copies(), hasLength(1));

    resas.remove(r);
    await service.synchroniser(r);
    expect(tel.evenements.keys, ['perso'], reason: 'les événements personnels restent intacts');
  });

  test('appels rapprochés : un seul événement, aucune écriture inutile', () async {
    await service.activer(google);
    final nouvelle = resa('RES-9');
    resas.add(nouvelle);
    await Future.wait([for (var i = 0; i < 3; i++) service.synchroniser(nouvelle)]);
    expect(copies(), hasLength(2));
    final avant = tel.ecritures;
    nouvelle.materielPrepare.add('Cire');
    await service.synchroniser(nouvelle);
    expect(tel.ecritures, avant);
  });

  test('après redémarrage ou réinstallation : pas de doublon', () async {
    await service.activer(google);
    final relance = nouveau();
    await relance.demarrer();
    expect(relance.actif, isTrue);
    expect(copies(), hasLength(1));

    coffre = CoffreMemoire(); // réglages perdus
    await nouveau().activer(google);
    expect(copies(), hasLength(1));
  });

  test('événement effacé à la main : recréé seulement à la vérification', () async {
    await service.activer(google);
    tel.evenements.removeWhere((k, _) => k != 'perso');
    await service.toutSynchroniser();
    expect(copies(), isEmpty);
    await service.toutSynchroniser(verifier: true);
    expect(copies(), hasLength(1));
  });

  test('changer de calendrier puis arrêter', () async {
    await service.activer(google);
    await service.activer(const AgendaInfo(id: 'autre', nom: 'Autre'));
    expect(tel.evenements.values.where((x) => x.e != null).single.agenda, 'autre');
    await service.desactiver(retirerEvenements: true);
    expect(copies(), isEmpty);
    expect(service.actif, isFalse);
  });

  test('panne du calendrier : signalée, puis rattrapée', () async {
    tel.panne = true;
    await service.activer(google);
    expect(service.enErreur, isTrue);
    tel.panne = false;
    await service.toutSynchroniser();
    expect(service.enErreur, isFalse);
    expect(copies(), hasLength(1));

    tel.panne = true;
    await service.desactiver(retirerEvenements: true);
    expect(service.actif, isTrue, reason: 'les événements non retirés doivent rester suivis');
  });
}
