import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../models/reservation_atelier.dart';

/// Rappels des ateliers clients sous forme de notifications locales
/// (fonctionnent hors ligne, même application fermée).
class RappelsService {
  RappelsService._();

  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _pret = false;

  static const _canal = AndroidNotificationDetails(
    'ateliers_clients',
    'Ateliers clients',
    channelDescription: 'Rappels avant les ateliers de peinture avec les clients et touristes',
    importance: Importance.high,
    priority: Priority.high,
    color: Color(0xFFA23E18),
  );

  static Future<void> initialiser() async {
    if (_pret || kIsWeb) return;
    try {
      tzdata.initializeTimeZones();
      // Côte d'Ivoire : GMT toute l'année (pas d'heure d'été).
      tz.setLocalLocation(tz.getLocation('Africa/Abidjan'));
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
      );
      _pret = true;
    } catch (e) {
      debugPrint('Rappels indisponibles : $e');
    }
  }

  /// Demande l'autorisation d'afficher des notifications (Android 13+).
  static Future<bool> demanderAutorisation() async {
    await initialiser();
    if (!_pret) return false;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? true;
  }

  /// (Re)programme tous les rappels d'une réservation.
  /// Retourne le nombre de rappels effectivement programmés (ceux dans le futur).
  static Future<int> programmer(ReservationAtelier r) async {
    await annuler(r);
    if (!_pret || r.statut == StatutReservation.annulee || r.statut == StatutReservation.terminee) return 0;
    final heure = DateFormat('HH:mm').format(r.debut);
    var n = 0;
    for (final rappel in r.rappels) {
      final quand = rappel.moment(r.debut);
      if (!quand.isAfter(DateTime.now())) continue;
      final titre = rappel == Rappel.veilleAuSoir ? 'Atelier demain à $heure' : 'Atelier aujourd’hui à $heure';
      try {
        await _plugin.zonedSchedule(
          r.idNotification(rappel),
          '🎨 $titre — ${r.client}',
          '${r.formule.nom} · ${r.participantsTexte} · Préparation ${(r.avancementPreparation * 100).round()} %',
          tz.TZDateTime.from(quand, tz.local),
          const NotificationDetails(android: _canal, iOS: DarwinNotificationDetails()),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: r.id,
        );
        n++;
      } catch (e) {
        debugPrint('Rappel non programmé : $e');
      }
    }
    return n;
  }

  static Future<void> annuler(ReservationAtelier r) async {
    if (!_pret) return;
    for (final rappel in Rappel.values) {
      await _plugin.cancel(r.idNotification(rappel));
    }
  }

  static const _canalStocks = AndroidNotificationDetails(
    'stocks',
    'Alertes de stock',
    channelDescription: 'Prévient quand une matière ou une pièce passe sous son seuil',
    importance: Importance.high,
    priority: Priority.high,
    color: Color(0xFFA23E18),
  );

  /// Prévient qu'un article vient de passer sous son seuil.
  static Future<void> alerterStock(String articleId, String titre, String detail) async {
    if (!_pret) return;
    try {
      await _plugin.show(
        0x40000000 + (articleId.hashCode & 0x0FFFFFFF),
        titre,
        detail,
        const NotificationDetails(android: _canalStocks, iOS: DarwinNotificationDetails()),
      );
    } catch (e) {
      debugPrint('Alerte de stock non affichée : $e');
    }
  }

  /// Notification immédiate (pour tester les rappels depuis la fiche).
  static Future<void> testerMaintenant(ReservationAtelier r) async {
    await initialiser();
    if (!_pret) return;
    await _plugin.show(
      r.idNotification(Rappel.matinMeme) + 3,
      '🎨 Rappel atelier — ${r.client}',
      '${r.formule.nom} · ${DateFormat('EEEE d MMMM à HH:mm', 'fr_FR').format(r.debut)}',
      const NotificationDetails(android: _canal, iOS: DarwinNotificationDetails()),
      payload: r.id,
    );
  }
}
