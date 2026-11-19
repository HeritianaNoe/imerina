import 'package:flutter/material.dart';
import '../main.dart';
import 'merina_ui.dart';

/// Boîte « Momba ny appli » : cadre en bois, parchemin, bandeau pourpre.
void showMerinaAboutDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (context) {
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: CarvedFrame(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!Responsive.of(context).compact) ...[
                    const Center(child: ZebuCrest(width: 190)),
                    const SizedBox(height: 6),
                  ],
                  Text(
                    'QUIZ IMERINA',
                    textAlign: TextAlign.center,
                    style: kDisplay(size: 22, color: kCrimson, spacing: 1.5),
                  ),
                  const SizedBox(height: 6),
                  const LambaDivider(),
                  const SizedBox(height: 10),
                  Text(
                    "Ity appli ity dia quiz mikasika ny tantara sy ny "
                    "kolontsain'ny Fanjakana Merina: ny mpanjaka nifandimby, "
                    "ny fombandrazana, ary ny toe-javatra lehibe niainan'ny "
                    "Fanjakana Merina.",
                    textAlign: TextAlign.center,
                    style: kBody(size: 18, height: 1.3),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Version 1.0.0',
                    textAlign: TextAlign.center,
                    style: kBody(
                        size: 15,
                        color: kInk.withValues(alpha: 0.7),
                        italic: true),
                  ),
                  Text(
                    '<> RASOLOMANANA Heritina Noe',
                    textAlign: TextAlign.center,
                    style: kBody(
                        size: 15,
                        color: kInk.withValues(alpha: 0.7),
                        italic: true),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: CrimsonButton(
                      label: 'HIDIO',
                      showArrow: false,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
