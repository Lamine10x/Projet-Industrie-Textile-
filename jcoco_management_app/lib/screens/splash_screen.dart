import 'dart:async';
import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../widgets/jcoco_visuels.dart';
import 'auth_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  int _progress = 42;
  String _statusMessage = 'Initialisation atelier...';
  Timer? _timer;
  late AnimationController _pulseController;

  final List<Map<String, dynamic>> _steps = [
    {'p': 58, 'text': 'Chargement des recettes végétales...'},
    {'p': 76, 'text': 'Vérification des alertes Uniwax...'},
    {'p': 92, 'text': 'Prêt pour l’atelier du jour !'},
    {'p': 100, 'text': 'Ouverture sécurisée...'},
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    int stepIdx = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 1050), (timer) {
      if (stepIdx < _steps.length) {
        setState(() {
          _progress = _steps[stepIdx]['p'];
          _statusMessage = _steps[stepIdx]['text'];
        });
        if (_progress >= 100) {
          timer.cancel();
          // Laisse le temps d'admirer le défilement, sauf si l'utilisateur touche « Déverrouiller ».
          Future.delayed(const Duration(milliseconds: 5500), () {
            if (mounted) _navigateToAuth();
          });
        }
        stepIdx++;
      }
    });
  }

  bool _navigationLancee = false;

  void _navigateToAuth() {
    if (_navigationLancee) return;
    _navigationLancee = true;
    _timer?.cancel();
    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, anim, secAnim) => const AuthScreen(),
          transitionsBuilder: (context, animation, secAnim, child) =>
              FadeTransition(opacity: animation, child: child),
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const clair = Colors.white;
    const clairDoux = Color(0xE6FFFFFF);
    return Scaffold(
      backgroundColor: const Color(0xFF1A0F0A),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Photos de l'atelier en défilement fluide
          const FondDefilant(
            dureeParImage: Duration(milliseconds: 2400),
            images: [
              AppImages.sechageCarres,
              AppImages.pontonIndigoOcre,
              AppImages.turquoiseMotifs,
              AppImages.batikOiseaux,
              AppImages.tiedyeJauneTurquoise,
              AppImages.tamponsAdinkra,
            ],
          ),
          // Voile chaud pour la lisibilité du logo et des textes
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xB31A0F0A), Color(0x592B140C), Color(0x802B140C), Color(0xE61A0F0A)],
                stops: [0, 0.35, 0.6, 1],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Haut : lieu + bouton Passer
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                        ),
                        child: const Text(
                          'GRAND-BASSAM · CI',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.1, color: clair),
                        ),
                      ),
                      GestureDetector(
                        onTap: _navigateToAuth,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            children: [
                              Text('Passer', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: clair)),
                              SizedBox(width: 4),
                              Icon(Icons.chevron_right, size: 14, color: clair),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Médaillon animé J.COCO
                  Column(
                    children: [
                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) {
                          final scale = 1.0 + (_pulseController.value * 0.06);
                          return Transform.scale(
                            scale: scale,
                            child: Container(
                              width: 142,
                              height: 142,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white.withValues(alpha: 0.45), width: 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.terracotta.withValues(alpha: 0.35 + 0.2 * _pulseController.value),
                                    blurRadius: 36,
                                    spreadRadius: 6,
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Container(
                                  width: 106,
                                  height: 106,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(30),
                                    boxShadow: const [
                                      BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 10)),
                                    ],
                                  ),
                                  child: const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      JcocoLogo(taille: 58),
                                      SizedBox(height: 4),
                                      Text(
                                        'ART BATIK',
                                        style: TextStyle(color: Color(0xFF1B1B1B), fontSize: 10.5, fontWeight: FontWeight.w900, letterSpacing: 2.0),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'J.COCO',
                        style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                          color: clair,
                          letterSpacing: 1,
                          shadows: [Shadow(color: Color(0x99000000), blurRadius: 14)],
                        ),
                      ),
                      const SizedBox(height: 8),
                      const SizedBox(
                        width: 170,
                        child: ClipRRect(borderRadius: BorderRadius.all(Radius.circular(3)), child: FriseBassam(hauteur: 8)),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'L’art du batik, l’âme de nos cultures',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          fontStyle: FontStyle.italic,
                          color: clair,
                          shadows: [Shadow(color: Color(0x99000000), blurRadius: 10)],
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Créer · Partager · Inspirer',
                        style: TextStyle(fontSize: 12, color: clairDoux, letterSpacing: 1.2),
                      ),
                    ],
                  ),

                  // Bas : progression + bouton
                  Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(strokeWidth: 2, color: clair),
                              ),
                              const SizedBox(width: 8),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                child: Text(
                                  _statusMessage,
                                  key: ValueKey(_statusMessage),
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: clairDoux),
                                ),
                              ),
                            ],
                          ),
                          Text('$_progress%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: clair)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          height: 6,
                          color: Colors.white.withValues(alpha: 0.2),
                          alignment: Alignment.centerLeft,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(end: (_progress / 100).clamp(0.0, 1.0)),
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.easeOutCubic,
                            builder: (ctx, v, _) => FractionallySizedBox(
                              widthFactor: v,
                              child: Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(colors: [AppColors.ocreGold, AppColors.terracotta]),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.terracotta,
                            foregroundColor: Colors.white,
                            elevation: 6,
                            shadowColor: Colors.black54,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: _navigateToAuth,
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('DÉVERROUILLER L’ATELIER', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.0)),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward, size: 16),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.lock_outline, size: 12, color: clairDoux),
                          SizedBox(width: 6),
                          Text('Accès sécurisé réservé à l’équipe', style: TextStyle(fontSize: 12, color: clairDoux)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
