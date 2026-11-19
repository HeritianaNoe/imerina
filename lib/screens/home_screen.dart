import 'package:flutter/material.dart';
import '../main.dart';
import '../widgets/merina_backdrop.dart';
import '../widgets/merina_ui.dart';
import 'quiz_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final Responsive r = Responsive.of(context);
    final bool wide = r.wide;
    final bool compact = r.compact;
    final bool isSmall = r.size.height < 700;
    final int totalQuestions = kTotalStages * kQuestionsPerStage;

    final Widget facts = Row(
      children: [
        Expanded(child: _Fact(value: '$kTotalStages', label: 'DINGANA', compact: compact)),
        const SizedBox(width: 8),
        Expanded(
            child: _Fact(
                value: '$totalQuestions', label: 'FANONTANIANA', compact: compact)),
        const SizedBox(width: 8),
        Expanded(
            child: _Fact(
                value: formatMmSs(kQuestionDurationSeconds),
                label: 'ISAKY NY IRAY',
                compact: compact)),
      ],
    );

    final Widget startButton = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const MerinaShield(width: 30),
        const SizedBox(width: 12),
        Expanded(
          child: CrimsonButton(
            label: 'MANOMBOKA NY QUIZ',
            expand: true,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const QuizScreen()),
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        const MerinaShield(width: 30),
      ],
    );

    final Widget version = Center(
      child: Text(
        'Version 1.0.0',
        style: kBody(
          size: 14,
          italic: true,
          color: kCream.withValues(alpha: 0.55),
        ),
      ),
    );

    // ---------- Paysage : blason + titre à gauche, infos + bouton à droite ----------
    final Widget wideLayout = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 5,
          child: CarvedFrame(
            compact: compact,
            padding: EdgeInsets.fromLTRB(
                22, compact ? 10 : 20, 22, compact ? 12 : 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ZebuCrest(width: compact ? 150 : 230),
                SizedBox(height: compact ? 4 : 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'QUIZ IMERINA',
                    textAlign: TextAlign.center,
                    style: kDisplay(
                      size: compact ? 34 : 50,
                      color: kCrimson,
                      height: 1.05,
                      spacing: 2,
                    ).copyWith(
                      shadows: [
                        Shadow(
                          color: kGoldDeep.withValues(alpha: 0.45),
                          offset: const Offset(0, 2),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: compact ? 4 : 10),
                const LambaDivider(),
                SizedBox(height: compact ? 4 : 10),
                Text(
                  "Fantaro ny tantaran'ny Fanjakana Merina",
                  textAlign: TextAlign.center,
                  style: kBody(
                    size: compact ? 18 : 23,
                    italic: true,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: compact ? 18 : 30),
        Expanded(
          flex: 4,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: RibbonBanner(
                  text: 'TANTARA MERINA',
                  fontSize: compact ? 13 : 15,
                  compact: compact,
                ),
              ),
              SizedBox(height: compact ? 12 : 22),
              facts,
              SizedBox(height: compact ? 14 : 26),
              startButton,
              SizedBox(height: compact ? 8 : 14),
              version,
            ],
          ),
        ),
      ],
    );

    // ---------- Portrait ----------
    final Widget tallLayout = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(
          child: RibbonBanner(text: 'TANTARA MERINA', fontSize: 15),
        ),
        SizedBox(height: isSmall ? 14 : 20),
        CarvedFrame(
          padding: EdgeInsets.fromLTRB(
              22, isSmall ? 14 : 20, 22, isSmall ? 16 : 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ZebuCrest(width: isSmall ? 200 : 240),
              SizedBox(height: isSmall ? 8 : 14),
              Text(
                'QUIZ\nIMERINA',
                textAlign: TextAlign.center,
                style: kDisplay(
                  size: isSmall ? 38 : 46,
                  color: kCrimson,
                  height: 1.05,
                  spacing: 2,
                ).copyWith(
                  shadows: [
                    Shadow(
                      color: kGoldDeep.withValues(alpha: 0.45),
                      offset: const Offset(0, 2),
                      blurRadius: 2,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const LambaDivider(),
              const SizedBox(height: 10),
              Text(
                "Fantaro ny tantaran'ny Fanjakana Merina",
                textAlign: TextAlign.center,
                style: kBody(
                  size: isSmall ? 19 : 22,
                  italic: true,
                  weight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
              SizedBox(height: isSmall ? 14 : 20),
              facts,
            ],
          ),
        ),
        SizedBox(height: isSmall ? 18 : 26),
        startButton,
        const SizedBox(height: 14),
        version,
      ],
    );

    return Scaffold(
      body: MerinaBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: r.size.width > 1000 ? 0 : (compact ? 14 : 18),
                vertical: compact ? 8 : 16,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 1000 : 500),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, child) => Opacity(
                    opacity: t,
                    child: Transform.translate(
                      offset: Offset(0, (1 - t) * 18),
                      child: child,
                    ),
                  ),
                  child: wide ? wideLayout : tallLayout,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Petite stèle de chiffres (plaque en parchemin sombre).
class _Fact extends StatelessWidget {
  final String value;
  final String label;
  final bool compact;
  const _Fact(
      {required this.value, required this.label, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: compact ? 6 : 9, horizontal: 4),
      decoration: BoxDecoration(
        color: kParchmentDeep.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: kGoldDeep.withValues(alpha: 0.8), width: 1.3),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value,
              style: kDisplay(
                  size: compact ? 18 : 22, color: kCrimson, height: 1)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: kDisplay(size: 9, color: kInk, spacing: 1.1),
            ),
          ),
        ],
      ),
    );
  }
}
