import 'package:flutter_test/flutter_test.dart';
import 'package:jcoco_management_app/core/utils/initiales.dart';

void main() {
  test('prénom + nom', () => expect(initialesDe('Awa Diallo'), 'AD'));
  test('titre ignoré', () => expect(initialesDe('Maître Jean Kouadio'), 'JK'));
  test('titre abrégé ignoré', () => expect(initialesDe('Mme Fatou Koné'), 'FK'));
  test('un seul mot', () => expect(initialesDe('Fatou'), 'F'));
  test('minuscules et espaces', () => expect(initialesDe('  yao   kouassi '), 'YK'));
  test('nom composé', () => expect(initialesDe('Lamine Touré-Diabaté'), 'LD'));
  test('lettre accentuée', () => expect(initialesDe('Émile Zadi'), 'ÉZ'));
  test('vide', () => expect(initialesDe(''), '?'));
  test('seulement un titre', () => expect(initialesDe('Maître'), 'M'));
}
