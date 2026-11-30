import 'package:flutter_test/flutter_test.dart';
import 'package:jcoco_management_app/services/whatsapp_service.dart';

void main() {
  group('WhatsAppService.normaliserNumero', () {
    test('numéro local ivoirien à 10 chiffres', () {
      expect(WhatsAppService.normaliserNumero('07 88 44 22 10'), '2250788442210');
    });

    test('numéro avec indicatif +225', () {
      expect(WhatsAppService.normaliserNumero('+225 07 88 44 22 10'), '2250788442210');
    });

    test('numéro avec préfixe international 00', () {
      expect(WhatsAppService.normaliserNumero('00225-07-88-44-22-10'), '2250788442210');
    });

    test('numéro invalide', () {
      expect(WhatsAppService.normaliserNumero('0788'), isNull);
      expect(WhatsAppService.normaliserNumero(''), isNull);
      expect(WhatsAppService.estValide('abc'), isFalse);
    });
  });
}
