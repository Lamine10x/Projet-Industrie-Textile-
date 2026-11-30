import 'package:flutter_test/flutter_test.dart';
import 'package:jcoco_management_app/models/reservation_atelier.dart';

void main() {
  ReservationAtelier resa({int participants = 4}) => ReservationAtelier(
        id: 'RES-0042',
        client: 'Famille Test',
        telephone: '07 88 44 22 10',
        debut: DateTime(2027, 2, 15, 10),
        participants: participants,
        formule: CatalogueFormules.tampons,
      );

  group('Matériel', () {
    test('quantités multipliées par le nombre de participants', () {
      final r = resa(participants: 4);
      expect(r.listeMateriel, contains('4 pièces (2 yards) · Coupon de coton blanc'));
      expect(r.listeMateriel, contains('1 kg · Cire d’abeille')); // 0,25 × 4
      expect(r.listeMateriel, contains('Tampons en bois (jeu complet)'));
    });

    test('avancement de la préparation', () {
      final r = resa();
      expect(r.avancementPreparation, 0);
      r.materielPrepare.addAll(r.listeMateriel);
      expect(r.avancementPreparation, 1);
    });
  });

  group('Facture', () {
    test('total, remise, acompte et reste à payer', () {
      final r = resa(participants: 4) // 4 × 15 000 = 60 000
        ..supplements.add(const LigneFacture('Pagne 4 yards', 35000))
        ..remisePourcent = 10 // -9 500
        ..acompte = 20000;
      expect(r.sousTotalAtelier, 60000);
      expect(r.total, 85500);
      expect(r.resteAPayer, 65500);
      expect(r.estSolde, isFalse);
      r.montantEncaisse = r.resteAPayer;
      expect(r.estSolde, isTrue);
    });

    test('numéro de facture lisible', () {
      expect(resa().numeroFacture, 'FA-202702-0042');
    });
  });

  group('Rappels', () {
    test('moments calculés depuis le début de l’atelier', () {
      final debut = DateTime(2027, 2, 15, 10);
      expect(Rappel.veilleAuSoir.moment(debut), DateTime(2027, 2, 14, 18));
      expect(Rappel.matinMeme.moment(debut), DateTime(2027, 2, 15, 7));
      expect(Rappel.deuxHeuresAvant.moment(debut), DateTime(2027, 2, 15, 8));
    });

    test('identifiants de notification distincts par rappel', () {
      final r = resa();
      final ids = Rappel.values.map(r.idNotification).toSet();
      expect(ids.length, Rappel.values.length);
    });
  });
}
