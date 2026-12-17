import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Photos de l'atelier (page Instagram @atelier.batik.jcoco, avec l'accord du gérant).
class AppImages {
  AppImages._();
  static const String pontonIndigoOcre = 'assets/images/ponton_indigo_ocre.jpg';
  static const String batikOiseaux = 'assets/images/batik_oiseaux.jpg';
  static const String tiedyeJauneTurquoise = 'assets/images/tiedye_jaune_turquoise.jpg';
  static const String turquoiseMotifs = 'assets/images/turquoise_motifs.jpg';
  static const String sechageCarres = 'assets/images/sechage_carres.jpg';
  static const String tamponsAdinkra = 'assets/images/tampons_adinkra.jpg';
  static const String logoPhoto = 'assets/images/logo_jcoco.jpg';

  /// Vidéo de l'atelier (tampons, pinceau, cire) jouée en boucle à l'inscription.
  static const String videoInscription = 'assets/videos/fond_inscription.mp4';

  /// Images défilant sur la bannière du tableau de bord.
  static const List<String> banniere = [sechageCarres, pontonIndigoOcre, turquoiseMotifs, tamponsAdinkra];

  /// Photos proposées pour illustrer une pièce du catalogue.
  static const List<String> galerie = [
    pontonIndigoOcre,
    sechageCarres,
    batikOiseaux,
    tiedyeJauneTurquoise,
    turquoiseMotifs,
    tamponsAdinkra,
  ];
}

/// Couleurs de la frise peinte sur les murs de l'atelier.
class CouleursBassam {
  CouleursBassam._();
  static const Color rouge = Color(0xFFD7262E);
  static const Color jaune = Color(0xFFF6C324);
  static const Color vert = Color(0xFF1E8A4C);
  static const Color noir = Color(0xFF1B1B1B);
  static const Color rose = Color(0xFFF2B6B0);
  static const Color orangeLogo = Color(0xFFF28C28);
  static const Color orangeFonce = Color(0xFFD9541E);
}

// ---------------------------------------------------------------------------
// LOGO J.COCO (papillon-fleur à 4 pétales)
// ---------------------------------------------------------------------------

/// Logo J.COCO dessiné en vectoriel : net à toutes les tailles, hors ligne.
class JcocoLogo extends StatelessWidget {
  final double taille;

  /// `true` : pétales clairs, pour un fond sombre.
  final bool surFondSombre;

  const JcocoLogo({super.key, this.taille = 40, this.surFondSombre = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: taille,
      height: taille,
      child: CustomPaint(painter: _LogoPainter(surFondSombre: surFondSombre)),
    );
  }
}

class _LogoPainter extends CustomPainter {
  final bool surFondSombre;
  _LogoPainter({required this.surFondSombre});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final contour = surFondSombre ? Colors.white : CouleursBassam.noir;
    final degrade = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [CouleursBassam.orangeLogo, CouleursBassam.orangeFonce],
    );

    // 4 pétales orientés en diagonale, alternant contour et plein dégradé.
    for (var i = 0; i < 4; i++) {
      final angle = -math.pi / 4 + i * math.pi / 2;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle);
      final petale = Path()
        ..moveTo(r * 0.18, 0)
        ..quadraticBezierTo(r * 0.55, -r * 0.62, r * 0.98, -r * 0.08)
        ..quadraticBezierTo(r * 0.62, r * 0.12, r * 0.18, 0)
        ..close();
      final petale2 = Path()
        ..moveTo(r * 0.18, 0)
        ..quadraticBezierTo(r * 0.55, r * 0.62, r * 0.98, r * 0.08)
        ..quadraticBezierTo(r * 0.62, -r * 0.12, r * 0.18, 0)
        ..close();
      final rect = Rect.fromLTWH(0, -r, r, r * 2);
      final plein = Paint()..shader = degrade.createShader(rect);
      final trait = Paint()
        ..color = contour
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.09
        ..strokeJoin = StrokeJoin.round;
      if (i.isEven) {
        canvas.drawPath(petale, plein);
        canvas.drawPath(petale2, trait);
      } else {
        canvas.drawPath(petale2, plein);
        canvas.drawPath(petale, trait);
      }
      canvas.restore();
    }

    // Cœur : anneau + point orange.
    canvas.drawCircle(c, r * 0.2, Paint()..color = contour);
    canvas.drawCircle(c, r * 0.11, Paint()..color = CouleursBassam.orangeLogo);
  }

  @override
  bool shouldRepaint(covariant _LogoPainter old) => old.surFondSombre != surFondSombre;
}

// ---------------------------------------------------------------------------
// FRISE GÉOMÉTRIQUE (inspirée des murs peints de l'atelier)
// ---------------------------------------------------------------------------

/// Bande décorative de losanges et triangles rouge / jaune / vert / noir.
class FriseBassam extends StatelessWidget {
  final double hauteur;
  const FriseBassam({super.key, this.hauteur = 14});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: hauteur,
      width: double.infinity,
      child: CustomPaint(painter: _FrisePainter()),
    );
  }
}

class _FrisePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final w = h * 2.2; // largeur d'un motif
    const couleurs = [CouleursBassam.rouge, CouleursBassam.jaune, CouleursBassam.vert, CouleursBassam.noir];
    canvas.drawRect(Offset.zero & size, Paint()..color = CouleursBassam.rose);
    var i = 0;
    for (double x = 0; x < size.width + w; x += w, i++) {
      final couleur = couleurs[i % couleurs.length];
      final accent = couleurs[(i + 1) % couleurs.length];
      // Losange principal
      final losange = Path()
        ..moveTo(x, h / 2)
        ..lineTo(x + w / 2, 0)
        ..lineTo(x + w, h / 2)
        ..lineTo(x + w / 2, h)
        ..close();
      canvas.drawPath(losange, Paint()..color = couleur);
      // Petit losange intérieur
      final interieur = Path()
        ..moveTo(x + w * 0.3, h / 2)
        ..lineTo(x + w / 2, h * 0.25)
        ..lineTo(x + w * 0.7, h / 2)
        ..lineTo(x + w / 2, h * 0.75)
        ..close();
      canvas.drawPath(interieur, Paint()..color = accent);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// ANIMATIONS
// ---------------------------------------------------------------------------

/// Fait apparaître son enfant en fondu + glissement, avec un décalage
/// proportionnel à [index] (effet « cascade » sur les listes).
class ApparitionDecalee extends StatefulWidget {
  final int index;
  final Widget child;
  const ApparitionDecalee({super.key, required this.index, required this.child});

  @override
  State<ApparitionDecalee> createState() => _ApparitionDecaleeState();
}

class _ApparitionDecaleeState extends State<ApparitionDecalee> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
  late final Animation<double> _courbe = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: 60 * widget.index.clamp(0, 8)), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _courbe,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.12), end: Offset.zero).animate(_courbe),
        child: widget.child,
      ),
    );
  }
}

/// Léger enfoncement au toucher, pour donner du relief aux cartes et boutons.
class PressionAnimee extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const PressionAnimee({super.key, required this.child, this.onTap});

  @override
  State<PressionAnimee> createState() => _PressionAnimeeState();
}

class _PressionAnimeeState extends State<PressionAnimee> {
  bool _appuye = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _appuye = true),
      onTapUp: (_) => setState(() => _appuye = false),
      onTapCancel: () => setState(() => _appuye = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _appuye ? 0.96 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Rejoue une petite pulsation chaque fois que [declencheur] change
/// (ex. : total du panier après un ajout).
class PulsationSurChangement extends StatefulWidget {
  final Object declencheur;
  final Widget child;
  const PulsationSurChangement({super.key, required this.declencheur, required this.child});

  @override
  State<PulsationSurChangement> createState() => _PulsationSurChangementState();
}

class _PulsationSurChangementState extends State<PulsationSurChangement> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));

  @override
  void didUpdateWidget(covariant PulsationSurChangement old) {
    super.didUpdateWidget(old);
    if (old.declencheur != widget.declencheur) _ctrl.forward(from: 0);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final t = _ctrl.value;
        final echelle = 1 + 0.18 * math.sin(t * math.pi);
        return Transform.scale(scale: echelle, child: child);
      },
      child: widget.child,
    );
  }
}

/// Fondu à chaque changement d'onglet, sans perdre l'état des onglets
/// (contrairement à un AnimatedSwitcher, l'IndexedStack est conservé).
class PileOngletsAnimee extends StatefulWidget {
  final int index;
  final List<Widget> children;
  const PileOngletsAnimee({super.key, required this.index, required this.children});

  @override
  State<PileOngletsAnimee> createState() => _PileOngletsAnimeeState();
}

class _PileOngletsAnimeeState extends State<PileOngletsAnimee> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 280), value: 1);

  @override
  void didUpdateWidget(covariant PileOngletsAnimee old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) _ctrl.forward(from: 0);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final courbe = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: courbe,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.025), end: Offset.zero).animate(courbe),
        child: IndexedStack(index: widget.index, children: widget.children),
      ),
    );
  }
}

/// Bannière photo défilante (fondu enchaîné + léger zoom « Ken Burns »).
class BannierePhotos extends StatefulWidget {
  final List<String> images;
  final double hauteur;
  final Widget? superposition;
  const BannierePhotos({super.key, required this.images, this.hauteur = 170, this.superposition});

  @override
  State<BannierePhotos> createState() => _BannierePhotosState();
}

class _BannierePhotosState extends State<BannierePhotos> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 5));
  int _courante = 0;

  @override
  void initState() {
    super.initState();
    _ctrl.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        setState(() => _courante = (_courante + 1) % widget.images.length);
        _ctrl.forward(from: 0);
      }
    });
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: widget.hauteur,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 900),
              child: AnimatedBuilder(
                key: ValueKey(_courante),
                animation: _ctrl,
                builder: (context, child) => Transform.scale(scale: 1.0 + 0.06 * _ctrl.value, child: child),
                child: Image.asset(widget.images[_courante], fit: BoxFit.cover, width: double.infinity),
              ),
            ),
            // Voile pour la lisibilité du texte
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0xB0000000)],
                  stops: [0.35, 1],
                ),
              ),
            ),
            if (widget.superposition != null) widget.superposition!,
            // Indicateurs de page
            Positioned(
              top: 12,
              right: 12,
              child: Row(
                children: List.generate(widget.images.length, (i) {
                  final actif = i == _courante;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.only(left: 4),
                    width: actif ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: actif ? Colors.white : Colors.white54,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// NOTIFICATION EN HAUT DE L'ÉCRAN (style maquette Figma)
// ---------------------------------------------------------------------------

OverlayEntry? _notificationCourante;

/// Affiche un bandeau sombre arrondi en haut de l'écran, avec une icône,
/// qui glisse depuis le haut puis disparaît tout seul.
void afficherNotification(BuildContext context, String message, {bool erreur = false}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _notificationCourante?.remove();
  _notificationCourante = null;

  late OverlayEntry entree;
  entree = OverlayEntry(
    builder: (ctx) => _BandeauNotification(
      message: message,
      erreur: erreur,
      onFin: () {
        if (_notificationCourante == entree) _notificationCourante = null;
        if (entree.mounted) entree.remove();
      },
    ),
  );
  _notificationCourante = entree;
  overlay.insert(entree);
}

class _BandeauNotification extends StatefulWidget {
  final String message;
  final bool erreur;
  final VoidCallback onFin;
  const _BandeauNotification({required this.message, required this.erreur, required this.onFin});

  @override
  State<_BandeauNotification> createState() => _BandeauNotificationState();
}

class _BandeauNotificationState extends State<_BandeauNotification> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));

  @override
  void initState() {
    super.initState();
    _ctrl.forward();
    Future.delayed(const Duration(milliseconds: 2400), () async {
      if (!mounted) return;
      await _ctrl.reverse();
      widget.onFin();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final courbe = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);
    final haut = MediaQuery.of(context).padding.top + 10;
    return Positioned(
      top: haut,
      left: 20,
      right: 20,
      child: IgnorePointer(
        child: FadeTransition(
          opacity: _ctrl,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, -1.2), end: Offset.zero).animate(courbe),
            child: Center(
              child: Material(
                color: const Color(0xFF0F1B33),
                elevation: 8,
                shadowColor: Colors.black45,
                borderRadius: BorderRadius.circular(30),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: widget.erreur ? const Color(0xFFFF8A80) : const Color(0xFF34D399), width: 1.6),
                        ),
                        padding: const EdgeInsets.all(2),
                        child: Icon(widget.erreur ? Icons.priority_high : Icons.check,
                            size: 13, color: widget.erreur ? const Color(0xFFFF8A80) : const Color(0xFF34D399)),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(widget.message,
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// FOND D'ACCUEIL DÉFILANT (photos en fondu enchaîné + zoom lent « Ken Burns »)
// ---------------------------------------------------------------------------

/// Fond plein écran qui enchaîne les [images] de façon fluide :
/// chaque photo zoome et glisse lentement, puis se fond dans la suivante.
class FondDefilant extends StatefulWidget {
  final List<String> images;
  final Duration dureeParImage;
  final Duration dureeFondu;

  const FondDefilant({
    super.key,
    required this.images,
    this.dureeParImage = const Duration(milliseconds: 3200),
    this.dureeFondu = const Duration(milliseconds: 1200),
  });

  @override
  State<FondDefilant> createState() => _FondDefilantState();
}

class _FondDefilantState extends State<FondDefilant> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: widget.dureeParImage + widget.dureeFondu,
  );
  int _index = 0;

  // Trajectoires de déplacement variées, pour ne jamais répéter le même mouvement.
  static const _trajets = [
    [Alignment(-0.3, -0.2), Alignment(0.3, 0.2)],
    [Alignment(0.3, 0.2), Alignment(-0.2, -0.3)],
    [Alignment(0.0, 0.4), Alignment(0.0, -0.3)],
    [Alignment(-0.4, 0.3), Alignment(0.3, -0.1)],
  ];

  @override
  void initState() {
    super.initState();
    _ctrl.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        setState(() => _index = (_index + 1) % widget.images.length);
        _ctrl.forward(from: 0);
      }
    });
    _ctrl.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Pré-charge les photos pour éviter tout à-coup au premier passage.
    for (final img in widget.images) {
      precacheImage(AssetImage(img), context);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _photo(int i, double t) {
    final trajet = _trajets[i % _trajets.length];
    final echelle = 1.08 + 0.14 * t;
    final alignement = Alignment.lerp(trajet[0], trajet[1], t)!;
    return Transform.scale(
      scale: echelle,
      alignment: alignement,
      child: Image.asset(
        widget.images[i],
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.dureeParImage + widget.dureeFondu;
    final debutFondu = widget.dureeParImage.inMilliseconds / total.inMilliseconds;
    final suivante = (_index + 1) % widget.images.length;

    // Chaque photo vit « fondu entrant + affichage + fondu sortant » : son
    // mouvement est calculé sur cette durée complète, donc sans à-coup
    // quand elle devient l'image principale.
    final totalMs = total.inMilliseconds;
    final fonduMs = widget.dureeFondu.inMilliseconds;
    final vieMs = totalMs + fonduMs;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = _ctrl.value;
        final ecouleMs = t * totalMs;
        final progresCourante = (fonduMs + ecouleMs) / vieMs;
        final progresSuivante = ((ecouleMs - widget.dureeParImage.inMilliseconds).clamp(0, fonduMs)) / vieMs;
        // Opacité de l'image suivante pendant la phase de fondu (courbe douce).
        final fondu = t <= debutFondu ? 0.0 : Curves.easeInOut.transform((t - debutFondu) / (1 - debutFondu));
        return Stack(
          fit: StackFit.expand,
          children: [
            _photo(_index, progresCourante),
            if (fondu > 0)
              Opacity(
                opacity: fondu,
                child: _photo(suivante, progresSuivante),
              ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// FOND VIDÉO EN BOUCLE
// ---------------------------------------------------------------------------

/// Vidéo d'arrière-plan muette qui tourne en boucle et remplit son cadre.
/// Affiche [imageSecours] le temps du chargement (ou si la vidéo échoue).
class VideoFond extends StatefulWidget {
  final String video;
  final String imageSecours;

  /// `false` : la vidéo est mise en pause (économie de batterie quand elle est masquée).
  final bool actif;

  const VideoFond({super.key, required this.video, required this.imageSecours, this.actif = true});

  @override
  State<VideoFond> createState() => _VideoFondState();
}

class _VideoFondState extends State<VideoFond> {
  late final VideoPlayerController _ctrl = VideoPlayerController.asset(
    widget.video,
    videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
  );
  bool _pret = false;

  @override
  void initState() {
    super.initState();
    _ctrl.initialize().then((_) async {
      await _ctrl.setLooping(true);
      await _ctrl.setVolume(0);
      if (widget.actif) await _ctrl.play();
      if (mounted) setState(() => _pret = true);
    }).catchError((_) {
      // Pas de vidéo : on garde simplement l'image de secours.
    });
  }

  @override
  void didUpdateWidget(covariant VideoFond old) {
    super.didUpdateWidget(old);
    if (!_pret || old.actif == widget.actif) return;
    widget.actif ? _ctrl.play() : _ctrl.pause();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(widget.imageSecours, fit: BoxFit.cover),
        AnimatedOpacity(
          opacity: _pret ? 1 : 0,
          duration: const Duration(milliseconds: 600),
          child: _pret
              ? FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: _ctrl.value.size.width,
                    height: _ctrl.value.size.height,
                    child: VideoPlayer(_ctrl),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// CHAMPS DE SAISIE
// ---------------------------------------------------------------------------

/// Icône de champ dans une pastille arrondie terracotta claire.
Widget iconeChamp(IconData icone) {
  return Padding(
    padding: const EdgeInsets.only(left: 10, right: 8),
    // Center empêche la pastille d'être étirée à la hauteur du champ.
    child: Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: const Color(0xFFA23E18).withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icone, size: 18, color: const Color(0xFFA23E18)),
      ),
    ),
  );
}

/// Thème commun à tous les champs de l'appli (style J.COCO).
InputDecorationTheme themeChampsJcoco() {
  const terracotta = Color(0xFFA23E18);
  const bordure = Color(0xFFE9DED5);
  OutlineInputBorder cadre(Color c, [double w = 1.2]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    isDense: false,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    prefixIconConstraints: const BoxConstraints(minWidth: 52, minHeight: 48),
    border: cadre(bordure),
    enabledBorder: cadre(bordure),
    focusedBorder: cadre(terracotta, 1.8),
    errorBorder: cadre(const Color(0xFFBA1A1A)),
    focusedErrorBorder: cadre(const Color(0xFFBA1A1A), 1.8),
    labelStyle: const TextStyle(fontSize: 13.5, color: Color(0xFF6B5E57), fontWeight: FontWeight.w500),
    floatingLabelStyle: const TextStyle(fontSize: 14, color: terracotta, fontWeight: FontWeight.w700),
    hintStyle: const TextStyle(fontSize: 13, color: Color(0xFFB3A69E)),
    helperStyle: const TextStyle(fontSize: 12, color: Color(0xFF8C7F78)),
    suffixIconColor: const Color(0xFF8C7F78),
  );
}

// ---------------------------------------------------------------------------
// IMAGE D'UNE PIÈCE (intégrée à l'appli ou photo prise avec le téléphone)
// ---------------------------------------------------------------------------

class ImagePiece extends StatelessWidget {
  final String chemin;
  final BoxFit fit;
  final double? largeur;
  final double? hauteur;
  const ImagePiece(this.chemin, {super.key, this.fit = BoxFit.cover, this.largeur, this.hauteur});

  @override
  Widget build(BuildContext context) {
    final secours = Container(
      width: largeur,
      height: hauteur,
      color: const Color(0xFFEDE3DA),
      child: const Icon(Icons.image_not_supported_outlined, color: Color(0xFFA23E18)),
    );
    if (chemin.startsWith('assets/')) {
      return Image.asset(chemin, fit: fit, width: largeur, height: hauteur, errorBuilder: (c, e, s) => secours);
    }
    return Image.file(File(chemin), fit: fit, width: largeur, height: hauteur, errorBuilder: (c, e, s) => secours);
  }
}
