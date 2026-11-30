import 'package:flutter_test/flutter_test.dart';
import 'package:jcoco_management_app/services/compte_service.dart';
import 'package:jcoco_management_app/services/securite.dart';

void main() {
  group('Securite', () {
    test('le hachage dépend du sel et ne contient pas le secret', () {
      final sel1 = Securite.nouveauSel();
      final sel2 = Securite.nouveauSel();
      final h1 = Securite.hacher('pin:1234', sel1, iterations: 50);
      expect(h1, isNot(contains('1234')));
      expect(h1, Securite.hacher('pin:1234', sel1, iterations: 50));
      expect(h1, isNot(Securite.hacher('pin:1234', sel2, iterations: 50)));
    });

    test('normalisation des réponses secrètes', () {
      expect(Securite.normaliserReponse('  Liane  de BASSAM '), 'liane de bassam');
      expect(Securite.normaliserReponse('Écorce dorée'), 'ecorce doree');
    });
  });

  group('CompteService', () {
    late CoffreMemoire coffre;
    late DateTime horloge;
    late CompteService compte;

    setUp(() async {
      coffre = CoffreMemoire();
      horloge = DateTime(2027, 1, 1, 10);
      compte = CompteService(coffre: coffre, maintenant: () => horloge);
      await compte.inscrire(
        nom: 'Awa Diallo',
        telephone: '07 88 44 22 10',
        motDePasse: 'Batik2026',
        pin: '4821',
        question: 'Nom de votre premier motif batik ?',
        reponse: 'Liane de Bassam',
      );
    });

    test('aucun secret n’est stocké en clair', () {
      final tout = coffre.donnees.values.join('|');
      expect(tout, isNot(contains('4821')));
      expect(tout, isNot(contains('Batik2026')));
      expect(tout.toLowerCase(), isNot(contains('liane')));
    });

    test('infos publiques du compte', () async {
      final i = await compte.infos();
      expect(i!.nom, 'Awa Diallo');
      expect(i.question, 'Nom de votre premier motif batik ?');
      expect(i.biometrieActivee, isFalse);
    });

    test('vérification du PIN et du mot de passe', () async {
      expect((await compte.verifierPin('4821')).succes, isTrue);
      expect((await compte.verifierPin('1234')).succes, isFalse);
      expect((await compte.verifierMotDePasse('Batik2026')).succes, isTrue);
      expect((await compte.verifierMotDePasse('admin')).succes, isFalse);
    });

    test('réponse secrète insensible à la casse et aux accents', () async {
      expect((await compte.verifierReponse('  LIANE de bassam ')).succes, isTrue);
      expect((await compte.verifierReponse('autre chose')).succes, isFalse);
    });

    test('blocage après 5 échecs, puis déblocage après 1 minute', () async {
      for (var i = 0; i < 4; i++) {
        final r = await compte.verifierPin('0000');
        expect(r.essaisRestants, 4 - i);
      }
      final bloque = await compte.verifierPin('0000');
      expect(bloque.estBloque, isTrue);
      // Même le bon PIN est refusé pendant le blocage
      expect((await compte.verifierPin('4821')).estBloque, isTrue);
      horloge = horloge.add(const Duration(minutes: 1, seconds: 1));
      expect((await compte.verifierPin('4821')).succes, isTrue);
    });

    test('récupération : nouveau PIN et nouveau mot de passe', () async {
      await compte.reinitialiser(nouveauPin: '7777', nouveauMotDePasse: 'Indigo99');
      expect((await compte.verifierPin('4821')).succes, isFalse);
      expect((await compte.verifierPin('7777')).succes, isTrue);
      expect((await compte.verifierMotDePasse('Indigo99')).succes, isTrue);
    });

    test('activation de la biométrie', () async {
      await compte.definirBiometrie(true);
      expect((await compte.infos())!.biometrieActivee, isTrue);
    });
  });
}
