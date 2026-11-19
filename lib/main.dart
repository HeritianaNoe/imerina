import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';
import 'screens/home_screen.dart';

/// ===== Palette « Tantara Merina » : bois sculpté, parchemin, or et pourpre =====
/// Anciennes constantes conservées (utilisées partout) mais ré-accordées.
const Color kDarkRed = Color(0xFF7E1519);
const Color kDarkerRed = Color(0xFF4F0B10);
const Color kWhite = Colors.white;

const Color kPaper = Color(0xFFF0DDB2); // parchemin
const Color kGold = Color(0xFFE2B95F);
const Color kInk = Color(0xFF3A1F10); // encre brune

/// Nouvelles couleurs du thème.
const Color kWoodDark = Color(0xFF24120A);
const Color kWood = Color(0xFF4A2814);
const Color kGoldBright = Color(0xFFF6D98A);
const Color kGoldDeep = Color(0xFF8A5E1E);
const Color kCrimson = Color(0xFF9A1E22);
const Color kParchment = Color(0xFFF0DDB2);
const Color kParchmentDeep = Color(0xFFD9BC82);
const Color kCream = Color(0xFFFBF1D8);
const Color kAmber = Color(0xFFE9A93B); // plaque sélectionnée (orange doré)

/// Titres : Cinzel (capitales romaines gravées, comme sur l'image de référence).
TextStyle kDisplay({
  required double size,
  Color color = kCream,
  FontWeight weight = FontWeight.w700,
  double height = 1.12,
  double spacing = 0,
}) {
  return TextStyle(
    fontFamily: 'Cinzel',
    fontFamilyFallback: const ['Georgia', 'Times New Roman', 'Noto Serif', 'serif'],
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: spacing,
  );
}

/// Texte courant et questions : Cormorant Garamond (lisible, élégant).
TextStyle kBody({
  required double size,
  Color color = kInk,
  FontWeight weight = FontWeight.w600,
  double height = 1.3,
  bool italic = false,
  double spacing = 0,
}) {
  return TextStyle(
    fontFamily: 'Cormorant',
    fontFamilyFallback: const ['Georgia', 'Times New Roman', 'Noto Serif', 'serif'],
    fontSize: size,
    fontWeight: weight,
    fontStyle: italic ? FontStyle.italic : FontStyle.normal,
    color: color,
    height: height,
    letterSpacing: spacing,
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Toutes les orientations sont permises : portrait ET paysage
  // (les écrans s'adaptent via Responsive).
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  // Status bar maivana mba hifanaraka amin'ny fond maizina.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: kWoodDark,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final bool isDesktop = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux);

  if (isDesktop) {
    await windowManager.ensureInitialized();

    const WindowOptions windowOptions = WindowOptions(
      size: Size(900, 680), 
      minimumSize: Size(900, 680),
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.normal,
      title: 'Imerina',
    );

    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }

  runApp(const MerinaQuizApp());
}

class MerinaQuizApp extends StatelessWidget {
  const MerinaQuizApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quiz Merina',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Cormorant',
        scaffoldBackgroundColor: kWoodDark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kCrimson,
          primary: kCrimson,
          secondary: kGoldDeep,
          surface: kParchment,
          brightness: Brightness.light,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: kWoodDark,
          foregroundColor: kCream,
          elevation: 0,
          centerTitle: true,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: kParchment,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: kGoldDeep, width: 2),
          ),
        ),
        pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
        }),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: kCrimson,
          linearTrackColor: Color(0xFFE6D1A0),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
