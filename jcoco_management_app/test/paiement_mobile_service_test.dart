import 'package:flutter_test/flutter_test.dart';
import 'package:jcoco_management_app/core/constants/paiement_config.dart';
import 'package:jcoco_management_app/services/paiement_mobile_service.dart';

void main() {
  test('le lien Wave contient le marchand et le montant', () {
    final lien = PaiementMobileService.lienWave(35000);
    expect(lien.host, 'pay.wave.com');
    expect(lien.path, '/m/${PaiementConfig.waveMerchantId}/c/ci/');
    expect(lien.queryParameters['amount'], '35000');
  });

  test('le message Orange Money reprend le numéro et le montant', () {
    final msg = PaiementMobileService.messageOrangeMoney(42000);
    expect(msg, contains(PaiementConfig.orangeMoneyNumero));
    expect(msg, contains('42000 FCFA'));
    expect(msg, contains('#144#'));
  });
}
