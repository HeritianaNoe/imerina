import 'package:flutter/material.dart';
import '../main.dart';
import '../widgets/merina_backdrop.dart';
import '../widgets/merina_ui.dart';
import 'home_screen.dart';
import 'quiz_screen.dart';

class ResultScreen extends StatelessWidget {
  final int score;
  final int total;

  const ResultScreen({super.key, required this.score, required this.total});

  String get _message {
    final ratio = score / total;
    if (ratio == 1.0) return "Mahavaky loha! Tena mahay tantara ianao.";
    if (ratio >= 0.7) return "Tsara be! Mahay ny tantaran'ny Merina ianao.";
    if (ratio >= 0.4) return "Tsara ihany, mbola misy hianarana kely.";
    return "Aza kivy, mianara bebe kokoa momba ny Merina.";
  }

  @override
  Widget build(BuildContext context) {
    final Responsive rs = Responsive.of(context);
    final bool wide = rs.wide;
    final bool compact = rs.compact;
    final bool isSmall = rs.size.height < 700;
    final double ringSize = compact ? 124 : (isSmall ? 150 : 180);
    final double ratio = total == 0 ? 0 : score / total;

    Widget ring() => TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: ratio),
          duration: const Duration(milliseconds: 1200),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => SizedBox(
            width: ringSize,
            height: ringSize,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: 1,
                    strokeWidth: 12,
                    color: kGoldDeep.withValues(alpha: 0.25),
                  ),
                ),
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: v,
                    strokeWidth: 12,
                    strokeCap: StrokeCap.round,
                    color: kCrimson,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$score',
                      style: kDisplay(
                        size: compact ? 38 : (isSmall ? 50 : 62),
                        color: kCrimson,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "AMIN'NY $total",
                      style: kDisplay(size: 12, color: kInk, spacing: 1.4),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

    final Widget messageText = Text(
      _message,
      textAlign: wide ? TextAlign.left : TextAlign.center,
      style: kBody(
        size: compact ? 20 : (isSmall ? 20 : 23),
        italic: true,
        height: 1.2,
      ),
    );

    final Widget frame = CarvedFrame(
      compact: compact,
      padding: EdgeInsets.fromLTRB(
          22, compact ? 12 : 18, 22, compact ? 14 : 22),
      child: wide
          ? Row(
              children: [
                ring(),
                const SizedBox(width: 22),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!compact)
                        const Center(child: ZebuCrest(width: 170)),
                      const SizedBox(height: 6),
                      const LambaDivider(),
                      const SizedBox(height: 8),
                      messageText,
                    ],
                  ),
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ZebuCrest(width: 190),
                const SizedBox(height: 10),
                ring(),
                const SizedBox(height: 14),
                const LambaDivider(),
                const SizedBox(height: 10),
                messageText,
              ],
            ),
    );

    final Widget retryBtn = CrimsonButton(
      label: 'AVERINA INDRAY',
      leadingIcon: Icons.replay_rounded,
      showArrow: false,
      expand: true,
      onPressed: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const QuizScreen()),
        );
      },
    );

    final Widget homeBtn = Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: kGoldBright.withValues(alpha: 0.7), width: 1.6),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const HomeScreen()),
              (route) => false,
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  "MIVERINA ANY AM-BOALOHANY",
                  style: kDisplay(size: 13, color: kGoldBright, spacing: 1),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return Scaffold(
      body: MerinaBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: rs.size.width > 1000 ? 0 : (compact ? 14 : 18),
                vertical: compact ? 8 : 16,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 820 : 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: RibbonBanner(
                        text: 'VITANAO NY QUIZ!',
                        compact: compact,
                      ),
                    ),
                    SizedBox(height: compact ? 10 : 18),
                    frame,
                    SizedBox(height: compact ? 12 : 22),
                    if (wide)
                      Row(
                        children: [
                          Expanded(child: retryBtn),
                          const SizedBox(width: 14),
                          Expanded(child: homeBtn),
                        ],
                      )
                    else ...[
                      retryBtn,
                      const SizedBox(height: 12),
                      homeBtn,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
