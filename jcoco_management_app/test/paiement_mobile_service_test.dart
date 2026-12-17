import 'package:flutter_test/flutter_test.dart';
import 'package:jcoco_management_app/core/constants/paiement_config.dart';
import 'package:jcoco_management_app/services/paiement_mobile_service.dart';

void main() {
  tearDown(() {
    PaiementConfig.waveMerchantId = '';
    PaiementConfig.orangeMoneyNumero = '';
  });

  test('le lien Wave contient le marchand et le montant', () {
    PaiementConfig.waveMerchantId = 'M_ci_test1234';
    final lien = PaiementMobileService.lienWave(35000);
    expect(lien.host, 'pay.wave.com');
    expect(lien.path, '/m/M_ci_test1234/c/ci/');
    expect(lien.queryParameters['amount'], '35000');
  });

  test('le message Orange Money reprend le numéro et le montant', () {
    PaiementConfig.orangeMoneyNumero = '07 00 00 00 00';
    final msg = PaiementMobileService.messageOrangeMoney(42000);
    expect(msg, contains('07 00 00 00 00'));
    expect(msg, contains('42000 FCFA'));
    expect(msg, contains('#144#'));
  });

  test('comptes marchands : lien Wave entier accepté, saisies fausses refusées', () {
    expect(PaiementConfig.nettoyer('wave', 'https://pay.wave.com/m/M_ci_Ab12Cd34/c/ci/'), 'M_ci_Ab12Cd34');
    expect(PaiementConfig.nettoyer('wave', 'https://pay.wave.com/'), isNull);
    expect(PaiementConfig.nettoyer('orange', '+225 0700000000'), '07 00 00 00 00');
    expect(PaiementConfig.nettoyer('orange', '0700'), isNull);
  });

  // Formulations variées : le texte exact des SMS change selon l'opérateur.
  group('lecture du SMS de confirmation', () {
    test('référence et montant, sans le solde ni les frais', () {
      final l = PaiementMobileService.lireSms('Vous avez recu 35 000F de 0700000000. Frais: 0F. Nouveau solde: 120.500F. ID de transaction: PP261217.1030.A12345.');
      expect(l.reference, 'PP261217.1030.A12345');
      expect(l.montants, {35000});
    });

    test('autres formulations', () {
      final l = PaiementMobileService.lireSms('Paiement de 35.000 FCFA reçu. Réf : T_8KD92LQ1');
      expect(l.reference, 'T_8KD92LQ1');
      expect(l.montants, {35000});
      expect(PaiementMobileService.lireSms('Transaction ID MP2612ABCD 35000.00 XOF').reference, 'MP2612ABCD');
      expect(PaiementMobileService.lireSms('Transaction ID MP2612ABCD 35000.00 XOF').montants, {35000});
    });

    test('un numéro de téléphone ou un texte banal n’est pas une référence', () {
      expect(PaiementMobileService.lireSms('Transaction de 0700000000 : 35000 FCFA').reference, isNull);
      expect(PaiementMobileService.lireSms('Bonjour, je paie demain').reference, isNull);
    });
  });
}
