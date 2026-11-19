import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../main.dart';

/// ============================================================
///  Kit visuel « Tantara Merina »
///  Bois sculpté • parchemin • bandeau-rouleau • médaillon chrono
///  plaques-boutons • ornements peints (cornes de zébu, boucliers…)
///  Tout est dessiné en code (CustomPaint) : aucune image externe
///  n'est nécessaire en dehors des deux textures wood/parchment.
/// ============================================================

const String kWoodAsset = 'assets/images/wood.jpg';
const String kParchmentAsset = 'assets/images/parchment.jpg';

/// Mesure utile pour adapter les écrans : portrait / paysage / téléphone compact.
/// Les marges système (encoche, barres) sont déjà retirées.
class Responsive {
  final Size size;
  const Responsive(this.size);

  factory Responsive.of(BuildContext context) {
    final MediaQueryData m = MediaQuery.of(context);
    return Responsive(Size(
      m.size.width - m.padding.horizontal,
      m.size.height - m.padding.vertical,
    ));
  }

  /// Paysage (largeur > hauteur).
  bool get wide => size.width > size.height;

  /// Hauteur très réduite (téléphone en paysage).
  bool get compact => size.height < 480;

  /// Assez large pour afficher les décors latéraux.
  bool get roomy => size.width >= 760;
}

const Color kOk = Color(0xFF2F6B3A);
const Color kBad = Color(0xFFA5271F);

// ------------------------------------------------------------
//  Fond de bois
// ------------------------------------------------------------
class WoodBackground extends StatelessWidget {
  final Widget child;
  const WoodBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          kWoodAsset,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const ColoredBox(color: kWood),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.1,
              colors: [
                Colors.black.withValues(alpha: 0.0),
                Colors.black.withValues(alpha: 0.62),
              ],
              stops: const [0.42, 1.0],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

// ------------------------------------------------------------
//  Cadre en bois sculpté + parchemin + filigrane d'or
// ------------------------------------------------------------
class CarvedFrame extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final bool compact;

  const CarvedFrame({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 18),
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final double wood = compact ? 8 : 11;
    return CustomPaint(
      foregroundPainter: _RivetPainter(wood),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(compact ? 14 : 20),
          image: const DecorationImage(
            image: AssetImage(kWoodAsset),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(Color(0x40000000), BlendMode.darken),
          ),
          border: Border.all(color: kGoldDeep, width: compact ? 2 : 2.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.55),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        padding: EdgeInsets.all(wood),
        child: CustomPaint(
          foregroundPainter: _FiligreePainter(compact ? 0.72 : 1.0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(compact ? 7 : 9),
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: kParchment,
                image: DecorationImage(
                  image: AssetImage(kParchmentAsset),
                  fit: BoxFit.cover,
                ),
              ),
              padding: padding,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Clous (rivets) dorés posés sur le bois du cadre : coins + milieux.
class _RivetPainter extends CustomPainter {
  final double wood;
  const _RivetPainter(this.wood);

  @override
  void paint(Canvas canvas, Size size) {
    final double o = wood / 2 + 1; // centre du clou dans la bordure de bois
    final double r = wood * 0.27;
    final List<Offset> pts = [
      Offset(o, o),
      Offset(size.width - o, o),
      Offset(o, size.height - o),
      Offset(size.width - o, size.height - o),
      Offset(size.width / 2, o),
      Offset(size.width / 2, size.height - o),
      Offset(o, size.height / 2),
      Offset(size.width - o, size.height / 2),
    ];
    for (final Offset p in pts) {
      canvas.drawCircle(
        p + const Offset(0, 0.8),
        r,
        Paint()..color = Colors.black.withValues(alpha: 0.5),
      );
      canvas.drawCircle(
        p,
        r,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.4, -0.4),
            colors: [Color(0xFFFFF0B8), kGoldDeep],
          ).createShader(Rect.fromCircle(center: p, radius: r)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RivetPainter old) => old.wood != wood;
}

class _FiligreePainter extends CustomPainter {
  final double scale;
  const _FiligreePainter(this.scale);

  @override
  void paint(Canvas canvas, Size size) {
    // Ombre intérieure : donne du relief au parchemin encastré dans le bois.
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(
        Offset.zero & size, Radius.circular(scale < 1 ? 7 : 9)));
    canvas.drawRect(
      (Offset.zero & size).inflate(8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..color = Colors.black.withValues(alpha: 0.30)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    canvas.restore();

    final Paint line = Paint()
      ..style = PaintingStyle.stroke
      ..color = kGoldDeep.withValues(alpha: 0.9)
      ..strokeWidth = 1.6;
    final Paint thin = Paint()
      ..style = PaintingStyle.stroke
      ..color = kGoldDeep.withValues(alpha: 0.5)
      ..strokeWidth = 0.8;

    final double i1 = 5 * scale + (scale < 1 ? 1 : 0);
    final double i2 = 10 * scale;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(i1, i1, size.width - 2 * i1, size.height - 2 * i1),
        const Radius.circular(6),
      ),
      line,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(i2, i2, size.width - 2 * i2, size.height - 2 * i2),
        const Radius.circular(4),
      ),
      thin,
    );

    final List<List<double>> corners = [
      [0, 0, 1, 1],
      [size.width, 0, -1, 1],
      [0, size.height, 1, -1],
      [size.width, size.height, -1, -1],
    ];
    for (final c in corners) {
      canvas.save();
      canvas.translate(c[0], c[1]);
      canvas.scale(c[2] * scale, c[3] * scale);
      _corner(canvas);
      canvas.restore();
    }
  }

  void _corner(Canvas canvas) {
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = kGoldDeep
      ..strokeWidth = 1.7;
    final Paint fill = Paint()..color = kGoldDeep;

    final Path curl = Path()
      ..moveTo(8, 34)
      ..cubicTo(8, 18, 18, 8, 34, 8);
    canvas.drawPath(curl, stroke);

    final Path curl2 = Path()
      ..moveTo(14, 28)
      ..cubicTo(14, 20, 20, 14, 28, 14);
    canvas.drawPath(curl2, stroke..strokeWidth = 1.0);

    canvas.drawCircle(const Offset(17, 17), 3.2, fill);
    canvas.drawCircle(
      const Offset(17, 17),
      6,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = kGoldDeep.withValues(alpha: 0.7)
        ..strokeWidth = 0.9,
    );
  }

  @override
  bool shouldRepaint(covariant _FiligreePainter old) => old.scale != scale;
}

// ------------------------------------------------------------
//  Bandeau-rouleau (titre)
// ------------------------------------------------------------
class RibbonBanner extends StatelessWidget {
  final String text;
  final double fontSize;
  final bool compact;

  const RibbonBanner({
    super.key,
    required this.text,
    this.fontSize = 15,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _RibbonPainter(),
      child: Padding(
        padding: EdgeInsets.symmetric(
            horizontal: compact ? 28 : 34, vertical: compact ? 6 : 10),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: kDisplay(
              size: fontSize,
              color: kCream,
              spacing: 1.3,
            ).copyWith(
              shadows: const [
                Shadow(color: Color(0xAA000000), blurRadius: 3, offset: Offset(0, 1.5)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width, h = size.height;
    const double notch = 15;
    final Path path = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w - notch, h / 2)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..lineTo(notch, h / 2)
      ..close();

    canvas.drawShadow(path, Colors.black, 5, true);
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB3262B), Color(0xFF6A1015)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round
        ..color = kGoldBright,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(notch + 5, 4.5, w - 2 * notch - 10, h - 9),
        const Radius.circular(3),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = kGoldBright.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ------------------------------------------------------------
//  Médaillon chronomètre (réveil ancien + anneau de progression)
// ------------------------------------------------------------
class ClockMedallion extends StatelessWidget {
  final int remaining;
  final int total;
  final double size;

  const ClockMedallion({
    super.key,
    required this.remaining,
    required this.total,
    this.size = 66,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ClockPainter(remaining, total)),
    );
  }
}

class _ClockPainter extends CustomPainter {
  final int remaining;
  final int total;
  const _ClockPainter(this.remaining, this.total);

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    final double r = size.width / 2;
    final double face = r * 0.80;
    final bool urgent = remaining <= 10;

    // Petites cloches du réveil.
    final Paint bell = Paint()..color = kGoldDeep;
    for (final double a in [-math.pi * 0.28, -math.pi * 0.72]) {
      final Offset o = c + Offset(math.cos(a), math.sin(a)) * (face * 1.02);
      canvas.drawCircle(o, r * 0.19, bell);
      canvas.drawCircle(o, r * 0.19, Paint()
        ..style = PaintingStyle.stroke
        ..color = kGoldBright
        ..strokeWidth = 1.2);
    }

    // Ombre + anneau d'or.
    canvas.drawCircle(
      c + const Offset(0, 3),
      face,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(
      c,
      face,
      Paint()
        ..shader = const SweepGradient(
          colors: [kGoldBright, kGoldDeep, kGoldBright, kGoldDeep, kGoldBright],
        ).createShader(Rect.fromCircle(center: c, radius: face)),
    );

    // Cadran crème.
    final double dial = face * 0.84;
    canvas.drawCircle(
      c,
      dial,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFFFF6DC), Color(0xFFE8D2A0)],
        ).createShader(Rect.fromCircle(center: c, radius: dial)),
    );

    // Graduations.
    final Paint tick = Paint()
      ..color = kInk.withValues(alpha: 0.8)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 12; i++) {
      final double a = i * math.pi / 6;
      final Offset d = Offset(math.sin(a), -math.cos(a));
      final double len = i % 3 == 0 ? dial * 0.2 : dial * 0.1;
      canvas.drawLine(c + d * (dial * 0.9), c + d * (dial * 0.9 - len), tick);
    }

    // Arc du temps restant.
    final double frac = total == 0 ? 0 : (remaining / total).clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: dial * 0.66),
      -math.pi / 2,
      2 * math.pi * frac,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3
        ..color = urgent ? const Color(0xFFD32F2F) : kCrimson,
    );

    // Aiguilles (la grande avance avec le temps écoulé).
    final double elapsed = 1 - frac;
    final double ma = elapsed * 2 * math.pi;
    final Paint hand = Paint()
      ..color = kInk
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        c, c + Offset(math.sin(ma), -math.cos(ma)) * (dial * 0.58), hand);
    final double ha = ma / 12 + math.pi * 0.35;
    canvas.drawLine(
        c,
        c + Offset(math.sin(ha), -math.cos(ha)) * (dial * 0.36),
        hand..strokeWidth = 2.6);
    canvas.drawCircle(c, 2.6, Paint()..color = kCrimson);
  }

  @override
  bool shouldRepaint(covariant _ClockPainter old) =>
      old.remaining != remaining || old.total != total;
}

// ------------------------------------------------------------
//  Petite plaque d'information (CHRONO / ÉTAPE)
// ------------------------------------------------------------
class InfoPlaque extends StatelessWidget {
  final String label;
  final String value;
  final bool urgent;
  final bool compact;

  const InfoPlaque({
    super.key,
    required this.label,
    required this.value,
    this.urgent = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: compact ? 9 : 12, vertical: compact ? 4 : 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF6E7C1), Color(0xFFDDC088)],
        ),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: kGoldDeep, width: 1.6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: kDisplay(
                size: compact ? 8.5 : 9.5, color: kCrimson, spacing: 1.2),
          ),
          const SizedBox(height: 1),
          Text(
            value,
            style: kDisplay(
              size: compact ? 14.5 : 17,
              color: urgent ? kBad : kInk,
              height: 1.05,
              spacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
//  Bouton rond en bois (retour, infos…)
// ------------------------------------------------------------
class WoodIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final double size;

  const WoodIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: Ink(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF6B3D1D), Color(0xFF2E170B)],
            ),
            border: Border.all(color: kGoldBright, width: 1.6),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: Icon(icon, color: kGoldBright, size: size * 0.5),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
//  Étapes : losanges (lamba) sur le bois
// ------------------------------------------------------------
class StageDiamonds extends StatelessWidget {
  final int total;
  final int current; // 1-based
  const StageDiamonds({super.key, required this.total, required this.current});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(total, (i) {
        final bool done = i < current - 1;
        final bool active = i == current - 1;
        final double s = active ? 13 : 10;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Transform.rotate(
            angle: math.pi / 4,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: s,
              height: s,
              decoration: BoxDecoration(
                color: active
                    ? kCrimson
                    : (done ? kGoldBright : Colors.transparent),
                border: Border.all(
                  color: (active || done)
                      ? kGoldBright
                      : kGoldBright.withValues(alpha: 0.4),
                  width: 1.5,
                ),
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: kGoldBright.withValues(alpha: 0.6),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        );
      }),
    );
  }
}

// ------------------------------------------------------------
//  Plaque de choix (A) B) C) D))
// ------------------------------------------------------------
enum PlaqueState { normal, correct, wrong }

class ChoicePlaque extends StatelessWidget {
  final String letter;
  final String text;
  final PlaqueState state;
  final VoidCallback onTap;
  final bool small;

  const ChoicePlaque({
    super.key,
    required this.letter,
    required this.text,
    required this.state,
    required this.onTap,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool ok = state == PlaqueState.correct;
    final bool bad = state == PlaqueState.wrong;

    final List<Color> colors = ok
        ? const [Color(0xFFE3EFC9), Color(0xFFB4D391)]
        : bad
            ? const [Color(0xFFF6CFC5), Color(0xFFE29A8D)]
            : const [Color(0xFFF7E9C6), Color(0xFFE2C78C)];
    final Color border = ok ? kOk : (bad ? kBad : kGoldDeep);

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: border, width: (ok || bad) ? 2.4 : 1.7),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          splashColor: kAmber.withValues(alpha: 0.5),
          highlightColor: kAmber.withValues(alpha: 0.35),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: small ? 7 : 11,
            ),
            child: Row(
              children: [
                Container(
                  width: small ? 28 : 32,
                  height: small ? 28 : 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: ok
                        ? kOk
                        : bad
                            ? kBad
                            : kGoldDeep.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: (ok || bad) ? Colors.transparent : kGoldDeep,
                      width: 1.4,
                    ),
                  ),
                  child: (ok || bad)
                      ? Icon(ok ? Icons.check_rounded : Icons.close_rounded,
                          color: Colors.white, size: 20)
                      : Text(
                          letter,
                          style: kDisplay(
                              size: small ? 14 : 16, color: kCrimson),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: kBody(
                      size: small ? 17 : 20,
                      weight: FontWeight.w700,
                      height: 1.15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
//  Bouton pourpre à bordure d'or (Manaraka › …)
// ------------------------------------------------------------
class CrimsonButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;
  final bool showArrow;
  final bool expand;

  const CrimsonButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.showArrow = true,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final Widget content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leadingIcon != null) ...[
          Icon(leadingIcon, color: kGoldBright, size: 20),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: kDisplay(size: 15, color: kCream, spacing: 0.8).copyWith(
              shadows: const [
                Shadow(color: Color(0x99000000), blurRadius: 2, offset: Offset(0, 1)),
              ],
            ),
          ),
        ),
        if (showArrow) ...[
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right_rounded, color: kGoldBright, size: 24),
        ],
      ],
    );

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFB3262B), Color(0xFF6A1015)],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kGoldBright, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 9,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          splashColor: kGoldBright.withValues(alpha: 0.35),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
            child: content,
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
//  Note de parchemin (explication)
// ------------------------------------------------------------
class ParchmentNote extends StatelessWidget {
  final String text;
  final double size;
  const ParchmentNote({super.key, required this.text, this.size = 17.5});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kGoldDeep.withValues(alpha: 0.7), width: 1.2),
        gradient: LinearGradient(
          colors: [
            kParchmentDeep.withValues(alpha: 0.55),
            kParchment.withValues(alpha: 0.35),
          ],
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 5,
              decoration: const BoxDecoration(
                color: kCrimson,
                borderRadius: BorderRadius.horizontal(left: Radius.circular(9)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
                child: Text(
                  text,
                  style: kBody(
                    size: size,
                    weight: FontWeight.w600,
                    italic: true,
                    height: 1.28,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
//  Blason : médaillon + cornes de zébu
// ------------------------------------------------------------
class ZebuCrest extends StatelessWidget {
  final double width;
  const ZebuCrest({super.key, this.width = 220});

  @override
  Widget build(BuildContext context) {
    final double h = width * 0.30;
    return SizedBox(
      width: width,
      height: h,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(child: CustomPaint(painter: _HornsPainter())),
          SizedBox(
            width: h * 0.95,
            height: h * 0.95,
            child: CustomPaint(painter: _CrestPainter()),
          ),
        ],
      ),
    );
  }
}

class _HornsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width, h = size.height;

    Path horn() => Path()
      ..moveTo(w * 0.44, h * 0.92)
      ..cubicTo(w * 0.20, h * 0.98, w * 0.02, h * 0.70, w * 0.05, h * 0.06)
      ..cubicTo(w * 0.15, h * 0.40, w * 0.28, h * 0.62, w * 0.44, h * 0.66)
      ..close();

    void drawHorn() {
      final Path p = horn();
      canvas.drawShadow(p, Colors.black, 3, true);
      canvas.drawPath(
        p,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF3D2), Color(0xFFC9A66B)],
          ).createShader(Rect.fromLTWH(0, 0, w * 0.5, h)),
      );
      canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFF5A3517),
      );
      // Stries de la corne.
      final Paint stria = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = const Color(0xFF5A3517).withValues(alpha: 0.5);
      for (final double t in [0.30, 0.52, 0.72]) {
        canvas.drawArc(
          Rect.fromLTWH(w * (0.02 + t * 0.2), h * (0.15 + t * 0.35),
              w * 0.12, h * 0.16),
          0.3,
          2.2,
          false,
          stria,
        );
      }
    }

    drawHorn();
    canvas.save();
    canvas.translate(w, 0);
    canvas.scale(-1, 1);
    drawHorn();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CrestPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    final double r = size.width / 2;

    canvas.drawCircle(
      c + const Offset(0, 2),
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const SweepGradient(
          colors: [kGoldBright, kGoldDeep, kGoldBright, kGoldDeep, kGoldBright],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(
      c,
      r * 0.80,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFB3262B), Color(0xFF5A0D12)],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.8)),
    );

    // Losange or (lamba) + losange intérieur.
    Path diamond(double k) => Path()
      ..moveTo(c.dx, c.dy - r * k)
      ..lineTo(c.dx + r * k, c.dy)
      ..lineTo(c.dx, c.dy + r * k)
      ..lineTo(c.dx - r * k, c.dy)
      ..close();
    canvas.drawPath(diamond(0.55), Paint()..color = kGoldBright);
    canvas.drawPath(diamond(0.34), Paint()..color = const Color(0xFF7E1519));
    canvas.drawCircle(c, r * 0.10, Paint()..color = kGoldBright);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ------------------------------------------------------------
//  Bouclier merina (décor des coins)
// ------------------------------------------------------------
class MerinaShield extends StatelessWidget {
  final double width;
  const MerinaShield({super.key, this.width = 34});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: width * 1.55,
      child: CustomPaint(painter: _ShieldPainter()),
    );
  }
}

class _ShieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Rect r = Offset.zero & size;
    final Rect body = r.deflate(2);

    canvas.drawShadow(Path()..addOval(body), Colors.black, 3, true);
    canvas.drawOval(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB3262B), Color(0xFF5A0D12)],
        ).createShader(body),
    );
    canvas.drawOval(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = kGoldBright,
    );
    canvas.drawOval(
      body.deflate(size.width * 0.12),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = kGoldBright.withValues(alpha: 0.7),
    );
    final Paint bar = Paint()
      ..color = kGoldBright.withValues(alpha: 0.85)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(size.width / 2, body.top + 4),
        Offset(size.width / 2, body.bottom - 4), bar);
    canvas.drawCircle(size.center(Offset.zero), size.width * 0.2,
        Paint()..color = kGoldBright);
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width * 0.2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF5A3517),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ------------------------------------------------------------
//  Séparateur « lamba » (losanges)
// ------------------------------------------------------------
class LambaDivider extends StatelessWidget {
  final Color color;
  const LambaDivider({super.key, this.color = kGoldDeep});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 14,
      width: double.infinity,
      child: CustomPaint(painter: _DividerPainter(color)),
    );
  }
}

class _DividerPainter extends CustomPainter {
  final Color color;
  _DividerPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final double cy = size.height / 2;
    final double cx = size.width / 2;
    final Paint line = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, cy), Offset(cx - 16, cy), line);
    canvas.drawLine(Offset(cx + 16, cy), Offset(size.width, cy), line);

    void d(double x, double r, bool filled) {
      final Path p = Path()
        ..moveTo(x, cy - r)
        ..lineTo(x + r, cy)
        ..lineTo(x, cy + r)
        ..lineTo(x - r, cy)
        ..close();
      canvas.drawPath(
        p,
        Paint()
          ..color = color
          ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    d(cx, 5.5, true);
    d(cx - 12, 3, false);
    d(cx + 12, 3, false);
  }

  @override
  bool shouldRepaint(covariant _DividerPainter old) => old.color != color;
}

// ------------------------------------------------------------
//  Format mm:ss
// ------------------------------------------------------------
String formatMmSs(int seconds) {
  final int s = seconds < 0 ? 0 : seconds;
  final String m = (s ~/ 60).toString().padLeft(2, '0');
  final String r = (s % 60).toString().padLeft(2, '0');
  return '$m:$r';
}


// ------------------------------------------------------------
//  Lamba suspendu (tissu rayé rouge/or) — décor des colonnes latérales
// ------------------------------------------------------------
class LambaCloth extends StatelessWidget {
  final double width;
  final double height;
  const LambaCloth({super.key, this.width = 54, this.height = 90});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: height,
        child: CustomPaint(painter: _ClothPainter()),
      );
}

class _ClothPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width, h = size.height;
    const double rod = 6;
    const double fringe = 9;

    final Path cloth = Path()..moveTo(3, rod);
    cloth.lineTo(w - 3, rod);
    cloth.lineTo(w - 3, h - fringe);
    final int teeth = 5;
    final double tw = (w - 6) / teeth;
    for (int i = 0; i < teeth; i++) {
      final double x = w - 3 - i * tw;
      cloth.lineTo(x - tw / 2, h);
      cloth.lineTo(x - tw, h - fringe);
    }
    cloth.close();

    canvas.drawShadow(cloth, Colors.black, 3, true);
    canvas.drawPath(
      cloth,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB3262B), Color(0xFF6A1015)],
        ).createShader(Offset.zero & size),
    );

    canvas.save();
    canvas.clipPath(cloth);
    final Paint gold = Paint()
      ..color = kGoldBright.withValues(alpha: 0.9)
      ..strokeWidth = 2;
    final Paint cream = Paint()
      ..color = kCream.withValues(alpha: 0.85)
      ..strokeWidth = 3;
    canvas.drawLine(Offset(w * 0.2, rod), Offset(w * 0.2, h), gold);
    canvas.drawLine(Offset(w * 0.8, rod), Offset(w * 0.8, h), gold);
    canvas.drawLine(Offset(w * 0.32, rod), Offset(w * 0.32, h), cream);
    canvas.drawLine(Offset(w * 0.68, rod), Offset(w * 0.68, h), cream);
    // Losanges centraux.
    final Paint dia = Paint()..color = kGoldBright;
    for (double y = rod + 14; y < h - fringe - 4; y += 20) {
      canvas.drawPath(
        Path()
          ..moveTo(w / 2, y - 6)
          ..lineTo(w / 2 + 6, y)
          ..lineTo(w / 2, y + 6)
          ..lineTo(w / 2 - 6, y)
          ..close(),
        dia,
      );
    }
    canvas.restore();

    canvas.drawPath(
      cloth,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = kGoldBright,
    );
    // Tringle en bois.
    final RRect bar = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, w, rod), const Radius.circular(3));
    canvas.drawRRect(bar, Paint()..color = const Color(0xFF3A1F10));
    canvas.drawRRect(
      bar,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = kGoldDeep,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ------------------------------------------------------------
//  Sagaie royale (lance) — décor des colonnes latérales
// ------------------------------------------------------------
class RoyalSpear extends StatelessWidget {
  final double width;
  final double height;
  const RoyalSpear({super.key, this.width = 28, this.height = 140});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: height,
        child: CustomPaint(painter: _SpearPainter()),
      );
}

class _SpearPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width, h = size.height;
    final double cx = w / 2;
    final double headH = math.min(h * 0.32, 46.0);

    // Hampe.
    canvas.drawLine(
      Offset(cx, headH - 2),
      Offset(cx, h),
      Paint()
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          colors: [Color(0xFF7A4A24), Color(0xFF3A1F10)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    // Fer en feuille.
    final Path leaf = Path()
      ..moveTo(cx, 0)
      ..cubicTo(w * 0.98, headH * 0.35, w * 0.9, headH * 0.78, cx, headH)
      ..cubicTo(w * 0.1, headH * 0.78, w * 0.02, headH * 0.35, cx, 0)
      ..close();
    canvas.drawShadow(leaf, Colors.black, 2, true);
    canvas.drawPath(
      leaf,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFFFFF0B8), kGoldDeep],
        ).createShader(Rect.fromLTWH(0, 0, w, headH)),
    );
    canvas.drawPath(
      leaf,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF5A3517),
    );
    canvas.drawLine(
      Offset(cx, 4),
      Offset(cx, headH - 4),
      Paint()
        ..strokeWidth = 1
        ..color = const Color(0xFF5A3517).withValues(alpha: 0.6),
    );
    // Garniture pourpre sous le fer.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, headH + 4), width: 12, height: 8),
        const Radius.circular(3),
      ),
      Paint()..color = kCrimson,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
