import 'package:flutter_test/flutter_test.dart';
import 'package:jcoco_management_app/models/reservation_atelier.dart';

void main() {
  ReservationAtelier resa({int adultes = 4, int enfants = 0}) => ReservationAtelier(
        id: 'RES-0042',
        client: 'Famille Test',
        telephone: '07 88 44 22 10',
        debut: DateTime(2027, 2, 15, 10),
        adultes: adultes,
        enfants: enfants,
        formule: CatalogueFormules.tampons,
      );

  group('Matériel', () {
    test('quantités multipliées par le nombre de participants', () {
      final r = resa(adultes: 1, enfants: 3);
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
      final r = resa(adultes: 4, enfants: 4) // 4 × 10 000 + 4 × 5 000 = 60 000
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

    test('tarif : 10 000 par adulte, 5 000 par enfant, 2 h 30', () {
      expect(resa(adultes: 2, enfants: 3).sousTotalAtelier, 35000);
      expect(resa(adultes: 1).sousTotalAtelier, 10000);
      expect(resa(adultes: 0, enfants: 6).sousTotalAtelier, 30000);
      expect(resa(adultes: 0, enfants: 6).lignesAtelier.single, (libelle: 'enfants', quantite: 6, prix: 5000));
      expect(resa().fin, DateTime(2027, 2, 15, 12, 30));
      expect(TarifAtelier.dureeTexte, '2 h 30');
    });

    test('un ancien prix par personne reste appliqué', () {
      final r = resa(adultes: 4)..prixParPersonneNegocie = 15000;
      expect(r.sousTotalAtelier, 60000);
      expect(r.lignesAtelier.single.prix, 15000);
    });

    test('participants en toutes lettres', () {
      expect(resa(adultes: 2, enfants: 1).participantsTexte, '2 adultes et 1 enfant');
      expect(resa(adultes: 1).participantsTexte, '1 adulte');
      expect(resa(adultes: 0, enfants: 3).participantsTexte, '3 enfants');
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
