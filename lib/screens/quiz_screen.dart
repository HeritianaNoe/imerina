import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/questions_loader.dart';
import '../main.dart';
import '../models/question.dart';
import '../widgets/about_dialog.dart';
import '../widgets/merina_ui.dart';
import 'result_screen.dart';

/// Fe-potoana (segondra) omena ny mpampiasa isaky ny fanontaniana.
const int kQuestionDurationSeconds = 60;

/// Isan'ny fanontaniana ao amin'ny dingana tsirairay, sy ny isan'ny dingana.
const int kQuestionsPerStage = 10;
const int kTotalStages = 5;

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late Future<List<Question>> _questionsFuture;

  int currentIndex = 0;
  int score = 0;
  int? selectedChoice;
  bool answered = false;
  bool? lastAnswerCorrect;

  // Dingana aorian'ny fanapahan-kevitra: 1) aseho ny valiny (maitso/mena),
  // 2) mivoaka mihilifilika ny safidy diso rehetra (eliminating),
  // 3) vao miditra ny valiny feno + ny bokotra manaraka (revealed).
  bool eliminating = false;
  bool revealed = false;

  // Pejy "miverina any am-piandohana" aseho aorian'ny diso, alohan'ny hanombohana
  // indray ny dingana.
  bool _showRetry = false;

  // Pejy fampahafantarana ny dingana manaraka: miseho kely rehefa vita ny
  // dingana iray, ary mandeha irery (tsy misy bokotra).
  bool _showStageIntro = false;
  int _pendingStageStart = 0;

  // Isan'ny dingana araka ny angon-drakitra (fa tsy ny constant fotsiny),
  // mba tsy hianjera raha latsaky ny 50 ny fanontaniana ao amin'ny JSON.
  int _totalStages = kTotalStages;

  Timer? _revealTimer;
  static const Duration _highlightDelay = Duration(milliseconds: 650);
  static const Duration _eliminateDuration = Duration(milliseconds: 600);

  // Fanontaniana aseho amin'ny dingana ankehitriny, miaraka amin'ny safidy
  // 3 na 4 (random) vaovao isaky ny miditra/miverina amin'ny dingana.
  List<Question> _stageQuestions = const [];

  // Ampitomboina isaky ny fanontaniana aseho, mba hisy animation foana
  // na dia mitovy aza ny fanontaniana tamin'ny fanandramana teo aloha.
  int _qSerial = 0;

  // Isan'ny "score" tamin'ny fiantombohan'ny dingana ankehitriny;
  // averina amin'io raha tsy mahamarina ny mpampiasa (miverina amin'ny
  // fiantombohan'ny dingana).
  int stageStartScore = 0;

  final AudioPlayer _audioPlayer = AudioPlayer();

  Timer? _timer;
  int remainingSeconds = kQuestionDurationSeconds;

  int get currentStage => (currentIndex ~/ kQuestionsPerStage) + 1;
  int get stageStartIndex =>
      (currentIndex ~/ kQuestionsPerStage) * kQuestionsPerStage;
  int get indexWithinStage => currentIndex - stageStartIndex;

  // Filaharan'ny toerana ao anatin'ny dingana ankehitriny (0..9), ahafahana
  // "random" ny filaharan'ny fanontaniana isaky ny miditra na miverina
  // amin'ny dingana iray.
  List<int> _stageOrder = List<int>.generate(kQuestionsPerStage, (i) => i);

  int _questionIndexFor(int stageStart, int withinStage) =>
      stageStart + _stageOrder[withinStage];

  void _enterStage(List<Question> all, int stageStart) {
    final int stageSize = math.min(kQuestionsPerStage, all.length - stageStart);
    _totalStages = (all.length + kQuestionsPerStage - 1) ~/ kQuestionsPerStage;
    _stageOrder = List<int>.generate(stageSize, (i) => i)..shuffle();
    _stageQuestions = List<Question>.generate(
      stageSize,
      (i) => all[_questionIndexFor(stageStart, i)].randomized(),
    );
    _revealTimer?.cancel();
    setState(() {
      currentIndex = stageStart;
      selectedChoice = null;
      answered = false;
      eliminating = false;
      revealed = false;
      _showRetry = false;
      _showStageIntro = false;
      lastAnswerCorrect = null;
      _qSerial++;
    });
    _startTimer();
  }

  /// Fandaharana ny fiovan'ny efijery aorian'ny valiny.
  void _beginReveal() {
    _revealTimer?.cancel();
    _revealTimer = Timer(_highlightDelay, () {
      if (!mounted) return;
      setState(() => eliminating = true);
      _revealTimer = Timer(_eliminateDuration, () {
        if (!mounted) return;
        setState(() => revealed = true);
      });
    });
  }

  @override
  void initState() {
    super.initState();
    // Mamaky ny fanontaniana avy amin'ny assets/data/questions.json
    _questionsFuture = QuestionsLoader.loadMerinaQuestions();
    _questionsFuture.then(
      (all) {
        if (mounted && all.isNotEmpty) _enterStage(all, 0);
      },
      // Aseho ao amin'ny FutureBuilder ny hadisoana; aza avela tsy voaraikitra.
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _revealTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  DateTime? _deadline;

  void _startTimer() {
    _timer?.cancel();
    _deadline = DateTime.now().add(
      const Duration(seconds: kQuestionDurationSeconds),
    );
    setState(() => remainingSeconds = kQuestionDurationSeconds);
    // Mampiasa "deadline" fa tsy mihena 1 isaky ny tick: mitazona ny fotoana
    // marina na dia nijanona kely aza ny appli (background) na nitaredretra ny tick.
    _timer = Timer.periodic(const Duration(milliseconds: 250), (timer) {
      if (!mounted) return;
      final int left =
          (_deadline!.difference(DateTime.now()).inMilliseconds / 1000).ceil();
      if (left <= 0) {
        timer.cancel();
        setState(() => remainingSeconds = 0);
        _handleTimeUp();
      } else if (left != remainingSeconds) {
        setState(() => remainingSeconds = left);
      }
    });
  }

  /// Mandefa feo iray avy ao amin'ny assets (ohatra 'sounds/retry.wav').
  Future<void> _playAsset(String assetPath) async {
    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource(assetPath));
    } catch (_) {
      // Aza avela hijanona ny quiz raha misy olana amin'ny fandefasana feo.
    }
  }

  Future<void> _playSound(bool isCorrect) =>
      _playAsset(isCorrect ? 'sounds/correct.wav' : 'sounds/wrong.wav');

  void _handleTimeUp() {
    if (answered) return; // efa novaliana talohan'ny fahataperan'ny fotoana
    setState(() {
      selectedChoice = null; // tsy nisafidy valiny ny mpampiasa
      answered = true;
      lastAnswerCorrect = false;
    });
    _playSound(false);
    _beginReveal();
  }

  void _selectAnswer(Question currentQuestion, int index) {
    if (answered) return; // sakano ny fisafidianana indroa
    // Sakano ny tap amin'ny card taloha mbola mivoaka (animation) fa efa
    // fanontaniana vaovao no ankehitriny.
    if (_stageQuestions.isEmpty ||
        !identical(currentQuestion, _stageQuestions[indexWithinStage])) {
      return;
    }
    _timer?.cancel();
    final bool isCorrect = index == currentQuestion.correctIndex;
    setState(() {
      selectedChoice = index;
      answered = true;
      lastAnswerCorrect = isCorrect;
      if (isCorrect) {
        score++;
      }
    });
    _playSound(isCorrect);
    _beginReveal();
  }

  void _restartStage(List<Question> questions) {
    if (!_showRetry) return; // sakano ny tap indroa
    _enterStage(questions, stageStartIndex);
  }

  void _nextQuestion(List<Question> questions) {
    // Sakano ny tap indroa (na tap alohan'ny hiseho ny valiny) izay
    // handingana fanontaniana.
    if (!answered || !revealed || _showRetry || _showStageIntro) return;

    if (lastAnswerCorrect == false) {
      // Tsy nahamarina -> aseho aloha ny pejy "miverina any am-piandohana";
      // rehefa tsindrina ny "Manomboka" vao hiditra indray ny dingana
      // (random indray ny filaharan'ny fanontaniana sy ny safidy).
      _revealTimer?.cancel();
      setState(() {
        score = stageStartScore;
        _showRetry = true;
      });
      _playAsset('sounds/retry.wav'); // feo rehefa miseho ny pejy "miverina"
      return;
    }

    if (currentIndex < questions.length - 1) {
      final int nextIndex = currentIndex + 1;
      if (nextIndex % kQuestionsPerStage == 0) {
        // Vao miditra dingana vaovao: io no lasa vodi-marika vaovao
        // hiverenana raha misy diso ao anatin'io dingana io, ary random
        // indray ny filaharan'ny fanontaniana ho an'io dingana vaovao io.
        stageStartScore = score;
        _revealTimer?.cancel();
        setState(() {
          _pendingStageStart = nextIndex;
          _showStageIntro = true;
        });
        _playAsset('sounds/stage_complete.wav'); // feo: vita ny dingana
      } else {
        _revealTimer?.cancel();
        setState(() {
          currentIndex = nextIndex;
          selectedChoice = null;
          answered = false;
          eliminating = false;
          revealed = false;
          lastAnswerCorrect = null;
          _qSerial++;
        });
        _startTimer();
      }
    } else {
      _timer?.cancel();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(score: score, total: questions.length),
        ),
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: kWoodDark,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: kWoodDark,
        body: WoodBackground(
          child: FutureBuilder<List<Question>>(
            future: _questionsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: kGoldBright),
                );
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      "Nisy olana teo am-pakana ny fanontaniana:\n${snapshot.error}",
                      textAlign: TextAlign.center,
                      style: kBody(size: 18, color: kCream),
                    ),
                  ),
                );
              }

              final questions = snapshot.data!;
              if (_stageQuestions.isEmpty) {
                return const Center(
                  child: CircularProgressIndicator(color: kGoldBright),
                );
              }
              final currentQuestion = _stageQuestions[indexWithinStage];
              final Widget quizView = _buildQuizView(currentQuestion, questions);

              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 480),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.0, 0.08),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                layoutBuilder: (current, previous) => Stack(
                  fit: StackFit.expand,
                  children: [...previous, if (current != null) current],
                ),
                child: _showRetry
                    ? _RetryStageView(
                        key: ValueKey('retry-$_qSerial'),
                        stage: currentStage,
                        totalStages: _totalStages,
                        onStart: () => _restartStage(questions),
                      )
                    : _showStageIntro
                        ? _StageIntroView(
                            key: ValueKey('intro-$_pendingStageStart'),
                            completedStage: currentStage,
                            nextStage: currentStage + 1,
                            totalStages: _totalStages,
                            score: score,
                            onDone: () {
                              if (mounted && _showStageIntro) {
                                _enterStage(questions, _pendingStageStart);
                              }
                            },
                          )
                        : quizView,
              );
            },
          ),
        ),
      ),
    );
  }

  // ---------- Mise en page globale (portrait / paysage) ----------
  Widget _switcher(Widget child, {Key? key}) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        layoutBuilder: (current, previous) => Stack(
          fit: StackFit.expand,
          children: [...previous, if (current != null) current],
        ),
        child: KeyedSubtree(key: ValueKey(_qSerial), child: child),
      );

  Widget _buildQuizView(Question q, List<Question> questions) {
    final Responsive r = Responsive.of(context);
    final bool wide = r.wide;
    final bool compact = r.compact;
    final bool isSmall = r.size.height < 700;
    final double sidePad = r.size.width > 1000 ? 24 : (compact ? 10 : 14);

    final Widget content = wide
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(compact: compact),
              SizedBox(height: compact ? 6 : 12),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: compact ? 118 : 156,
                      child: _buildRail(compact: compact),
                    ),
                    SizedBox(width: compact ? 10 : 16),
                    Expanded(
                      child: _switcher(
                        _buildBody(q, questions,
                            isSmall: isSmall, wide: true, compact: compact),
                      ),
                    ),
                    if (r.roomy) ...[
                      SizedBox(width: compact ? 10 : 16),
                      SizedBox(
                        width: compact ? 38 : 54,
                        child: _buildSideDecor(compact: compact),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(compact: false),
              SizedBox(height: isSmall ? 8 : 12),
              _buildHud(),
              SizedBox(height: isSmall ? 8 : 12),
              Expanded(
                child: _switcher(
                  _buildBody(q, questions,
                      isSmall: isSmall, wide: false, compact: false),
                ),
              ),
            ],
          );

    return KeyedSubtree(
      key: const ValueKey('quiz-view'),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: wide ? 1100 : 560),
            child: Padding(
              padding: EdgeInsets.fromLTRB(sidePad, compact ? 4 : 6, sidePad,
                  compact ? 6 : 12),
              child: content,
            ),
          ),
        ),
      ),
    );
  }

  // ---------- En-tête : retour • bandeau-rouleau • infos ----------
  Widget _buildHeader({bool compact = false}) {
    return Row(
      children: [
        WoodIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Miverina',
          size: compact ? 36 : 42,
          onPressed: () => Navigator.maybePop(context),
        ),
        SizedBox(width: compact ? 8 : 10),
        Expanded(
          child: RibbonBanner(
            text: 'DINGANA $currentStage/$_totalStages  \u2022  TANTARA MERINA',
            fontSize: compact ? 12.5 : 14,
            compact: compact,
          ),
        ),
        SizedBox(width: compact ? 8 : 10),
        WoodIconButton(
          icon: Icons.info_outline_rounded,
          tooltip: 'Momba ny appli',
          size: compact ? 36 : 42,
          onPressed: () => showMerinaAboutDialog(context),
        ),
      ],
    );
  }

  // ---------- HUD portrait : médaillon chrono • plaques • étapes ----------
  Widget _buildHud() {
    final bool urgent = remainingSeconds <= 10;
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ClockMedallion(
              remaining: remainingSeconds,
              total: kQuestionDurationSeconds,
              size: 62,
            ),
            const SizedBox(width: 10),
            InfoPlaque(
              label: 'CHRONO',
              value: formatMmSs(remainingSeconds),
              urgent: urgent,
            ),
            const Spacer(),
            InfoPlaque(
              label: 'FANONTANIANA',
              value: '${indexWithinStage + 1} / ${_stageQuestions.length}',
            ),
          ],
        ),
        const SizedBox(height: 10),
        StageDiamonds(total: _totalStages, current: currentStage),
      ],
    );
  }

  // ---------- Colonne gauche (paysage) : chrono, question, étapes, lamba ----------
  Widget _buildRail({required bool compact}) {
    final bool urgent = remainingSeconds <= 10;
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: ClockMedallion(
                  remaining: remainingSeconds,
                  total: kQuestionDurationSeconds,
                  size: compact ? 58 : 80,
                ),
              ),
              SizedBox(height: compact ? 8 : 12),
              InfoPlaque(
                label: 'CHRONO',
                value: formatMmSs(remainingSeconds),
                urgent: urgent,
                compact: compact,
              ),
              SizedBox(height: compact ? 6 : 10),
              InfoPlaque(
                label: 'FANONTANIANA',
                value: '${indexWithinStage + 1} / ${_stageQuestions.length}',
                compact: compact,
              ),
              SizedBox(height: compact ? 10 : 16),
              FittedBox(
                fit: BoxFit.scaleDown,
                child:
                    StageDiamonds(total: _totalStages, current: currentStage),
              ),
              if (!compact) ...[
                const SizedBox(height: 18),
                const Center(child: LambaCloth(width: 56, height: 84)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Colonne droite (paysage) : sagaie + bouclier ----------
  Widget _buildSideDecor({required bool compact}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) => Center(
              child: RoyalSpear(
                width: compact ? 22 : 30,
                height: math.min(c.maxHeight, compact ? 150 : 210),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        MerinaShield(width: compact ? 26 : 36),
      ],
    );
  }

  // ---------- Cadre sculpté : question + choix + explication ----------
  Widget _buildBody(
    Question q,
    List<Question> questions, {
    required bool isSmall,
    required bool wide,
    required bool compact,
  }) {
    final double qSize = compact ? 20 : (wide ? 26 : (isSmall ? 22 : 25));

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 6),
      child: CarvedFrame(
        compact: compact,
        padding: EdgeInsets.fromLTRB(
          compact ? 14 : 18,
          compact ? 8 : (isSmall ? 12 : 16),
          compact ? 14 : 18,
          compact ? 10 : 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!compact) ...[
              Center(child: ZebuCrest(width: wide ? 130 : 150)),
              const SizedBox(height: 4),
            ],
            Text(
              'FANONTANIANA ${currentIndex + 1}',
              textAlign: TextAlign.center,
              style: kDisplay(size: compact ? 11 : 13, color: kCrimson, spacing: 2),
            ),
            SizedBox(height: compact ? 2 : 6),
            const LambaDivider(),
            SizedBox(height: compact ? 4 : 10),
            // Le texte s'étire à sa hauteur naturelle : jamais coupé.
            Text(
              q.questionText,
              textAlign: TextAlign.center,
              style: kBody(
                size: qSize,
                weight: FontWeight.w700,
                color: kDarkRed,
                height: 1.18,
              ),
            ),
            SizedBox(height: compact ? 8 : (isSmall ? 12 : 16)),
            if (wide)
              _buildChoicesWide(q, compact)
            else
              for (int i = 0; i < q.choices.length; i++)
                _EliminableTile(
                  eliminated: eliminating && i != q.correctIndex,
                  direction: i.isEven ? -1 : 1,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildChoice(q, i, isSmall),
                  ),
                ),
            if (revealed)
              _SlideUpFadeIn(
                key: ValueKey('result-$_qSerial'),
                child: Padding(
                  padding: EdgeInsets.only(top: wide ? 10 : 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (lastAnswerCorrect == false) _buildFailBanner(compact),
                      ParchmentNote(
                          text: q.explanation, size: compact ? 15.5 : 17.5),
                    ],
                  ),
                ),
              ),
            if (revealed)
              _SlideUpFadeIn(
                key: ValueKey('next-$_qSerial'),
                delayMs: 160,
                child: Padding(
                  padding: EdgeInsets.only(top: compact ? 10 : 16, bottom: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (!compact) ...[
                        const MerinaShield(width: 24),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                                maxWidth: wide ? 360 : double.infinity),
                            child: _buildNextButton(questions),
                          ),
                        ),
                      ),
                      if (!compact) ...[
                        const SizedBox(width: 10),
                        const MerinaShield(width: 24),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Paysage : les choix sont en grille 2 colonnes (comme sur l'image).
  /// Après la réponse, les mauvais glissent dehors puis le bon choix
  /// s'élargit sur toute la ligne.
  Widget _buildChoicesWide(Question q, bool compact) {
    return LayoutBuilder(
      builder: (context, cons) {
        const double gap = 10;
        final double full = cons.maxWidth;
        final double half = (full - gap) / 2;
        final int n = q.choices.length;
        final List<Widget> tiles = [];
        for (int i = 0; i < n; i++) {
          final bool isRight = i == q.correctIndex;
          if (revealed && !isRight) continue; // déjà sortis : on les retire
          final bool lastOdd = n.isOdd && i == n - 1;
          final double w =
              (revealed && isRight) || lastOdd ? full : half;
          tiles.add(
            AnimatedContainer(
              key: ValueKey('choice-$_qSerial-$i'),
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              width: w,
              child: _EliminableTile(
                eliminated: eliminating && !isRight,
                direction: i.isEven ? -1 : 1,
                child: _buildChoice(q, i, compact),
              ),
            ),
          );
        }
        return Wrap(spacing: gap, runSpacing: gap, children: tiles);
      },
    );
  }

  Widget _buildChoice(Question q, int index, bool small) {
    final bool isCorrect = answered && index == q.correctIndex;
    final bool isWrong = answered && index == selectedChoice && !isCorrect;
    return ChoicePlaque(
      letter: '${String.fromCharCode(65 + index)})',
      text: q.choices[index],
      small: small,
      state: isCorrect
          ? PlaqueState.correct
          : (isWrong ? PlaqueState.wrong : PlaqueState.normal),
      onTap: () => _selectAnswer(q, index),
    );
  }

  Widget _buildFailBanner(bool compact) {
    return Container(
      padding: EdgeInsets.all(compact ? 8 : 12),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: kBad.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kBad.withValues(alpha: 0.7), width: 1.3),
      ),
      child: Row(
        children: [
          const Icon(Icons.replay_rounded, size: 22, color: kBad),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              selectedChoice == null
                  ? "Tapitra ny fotoana! Hiverina amin'ny fiantombohan'ny dingana $currentStage ianao."
                  : "Diso! Hiverina amin'ny fiantombohan'ny dingana $currentStage ianao.",
              style: kBody(
                size: compact ? 15.5 : 17,
                weight: FontWeight.w700,
                color: kBad,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextButton(List<Question> questions) {
    final bool retry = lastAnswerCorrect == false;
    return CrimsonButton(
      label: retry
          ? 'ANDRAMO INDRAY'
          : (currentIndex < questions.length - 1
              ? 'MANARAKA'
              : 'HIJERY NY VALINY'),
      leadingIcon: retry ? Icons.replay_rounded : null,
      showArrow: !retry,
      expand: true,
      onPressed: () => _nextQuestion(questions),
    );
  }
}

/// Safidy iray izay mivoaka mihilifilika (havia/havanana) miaraka amin'ny
/// fahaverezan'ny hatsaran-tarehy, avy eo mikorontana ny haavony mba hisarihan'ny
/// safidy sisa miakatra tsara tarehy.
class _EliminableTile extends StatefulWidget {
  const _EliminableTile({
    required this.eliminated,
    required this.direction,
    required this.child,
  });

  final bool eliminated;

  /// -1 = mivoaka mankany havia, 1 = mankany havanana.
  final int direction;
  final Widget child;

  @override
  State<_EliminableTile> createState() => _EliminableTileState();
}

class _EliminableTileState extends State<_EliminableTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  late final Animation<double> _slide = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.0, 0.65, curve: Curves.easeInCubic),
  );
  late final Animation<double> _collapse = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.45, 1.0, curve: Curves.easeInOutCubic),
  );

  @override
  void initState() {
    super.initState();
    if (widget.eliminated) _controller.value = 1;
  }

  @override
  void didUpdateWidget(covariant _EliminableTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.eliminated && !oldWidget.eliminated) {
      _controller.forward();
    } else if (!widget.eliminated && oldWidget.eliminated) {
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizeTransition(
      sizeFactor: ReverseAnimation(_collapse),
      axisAlignment: -1,
      child: FadeTransition(
        opacity: ReverseAnimation(_slide),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: Offset.zero,
            end: Offset(1.15 * widget.direction, 0),
          ).animate(_slide),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Miditra mihilifilika miakatra avy ambany miaraka amin'ny fade.
class _SlideUpFadeIn extends StatelessWidget {
  const _SlideUpFadeIn({super.key, required this.child, this.delayMs = 0});

  final Widget child;

  /// Fiandrasana (ms) alohan'ny hanombohan'ny animation.
  final int delayMs;

  @override
  Widget build(BuildContext context) {
    final int total = 420 + delayMs;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delayMs / total, 1, curve: Curves.easeOutCubic),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 28),
          child: child,
        ),
      ),
      child: child,
    );
  }
}



/// Page affichée après une erreur : retour au début de l'étape.
class _RetryStageView extends StatefulWidget {
  const _RetryStageView({
    super.key,
    required this.stage,
    required this.totalStages,
    required this.onStart,
  });

  final int stage;
  final int totalStages;
  final VoidCallback onStart;

  @override
  State<_RetryStageView> createState() => _RetryStageViewState();
}

class _RetryStageViewState extends State<_RetryStageView>
    with TickerProviderStateMixin {
  late final AnimationController _entry = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..forward();

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  Animation<double> _interval(double a, double b, Curve c) =>
      CurvedAnimation(parent: _entry, curve: Interval(a, b, curve: c));

  @override
  void dispose() {
    _entry.dispose();
    _pulse.dispose();
    super.dispose();
  }

  Widget _slideFade(Animation<double> anim, double dy, Widget child) {
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween<Offset>(begin: Offset(0, dy), end: Offset.zero)
            .animate(anim),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Responsive r = Responsive.of(context);
    final bool wide = r.wide;
    final bool compact = r.compact;
    final double disc = compact ? 70 : 90;

    final iconAnim = _interval(0.0, 0.55, Curves.elasticOut);
    final spinAnim = _interval(0.0, 0.6, Curves.easeOutCubic);
    final titleAnim = _interval(0.35, 0.7, Curves.easeOutCubic);
    final textAnim = _interval(0.45, 0.8, Curves.easeOutCubic);
    final buttonAnim = _interval(0.65, 1.0, Curves.easeOutCubic);

    final Widget icon = SizedBox(
      width: wide ? disc + 56 : null,
      height: compact ? disc + 40 : (disc + 56),
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) {
                final double t = _pulse.value;
                return Container(
                  width: disc + 56 * t,
                  height: disc + 56 * t,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: kCrimson.withValues(alpha: 0.35 * (1 - t)),
                      width: 2,
                    ),
                  ),
                );
              },
            ),
            ScaleTransition(
              scale: iconAnim,
              child: AnimatedBuilder(
                animation: spinAnim,
                builder: (context, child) => Transform.rotate(
                  angle: -2 * math.pi * spinAnim.value,
                  child: child,
                ),
                child: Container(
                  width: disc,
                  height: disc,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFB3262B), Color(0xFF5A0D12)],
                    ),
                    border: Border.all(color: kGoldBright, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.45),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.history_rounded,
                    size: disc * 0.55,
                    color: kGoldBright,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final Widget textBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _slideFade(
          titleAnim,
          0.25,
          Text(
            'MIVERINA ANY AM-PIANDOHANA',
            textAlign: wide ? TextAlign.left : TextAlign.center,
            style: kDisplay(
              size: compact ? 17 : 20,
              color: kCrimson,
              height: 1.2,
              spacing: 1.2,
            ),
          ),
        ),
        SizedBox(height: compact ? 4 : 8),
        const LambaDivider(),
        SizedBox(height: compact ? 6 : 10),
        _slideFade(
          textAnim,
          0.25,
          Text(
            "Diso ny valinao, ka hiverina amin'ny fanontaniana "
            "voalohany amin'ny dingana ${widget.stage}/${widget.totalStages} "
            "ianao. Mivadika ny filaharan'ny fanontaniana sy ny safidy.",
            textAlign: wide ? TextAlign.left : TextAlign.center,
            style: kBody(
                size: compact ? 17 : 19, height: 1.25, italic: true),
          ),
        ),
        SizedBox(height: compact ? 12 : 22),
        _slideFade(
          buttonAnim,
          0.6,
          CrimsonButton(
            label: 'MANOMBOKA',
            leadingIcon: Icons.play_arrow_rounded,
            showArrow: false,
            expand: true,
            onPressed: widget.onStart,
          ),
        ),
      ],
    );

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
              horizontal: compact ? 14 : 18, vertical: compact ? 8 : 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: wide ? 760 : 460),
            child: CarvedFrame(
              compact: compact,
              padding: EdgeInsets.all(compact ? 16 : 22),
              child: wide
                  ? Row(
                      children: [
                        icon,
                        const SizedBox(width: 18),
                        Expanded(child: textBlock),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [icon, const SizedBox(height: 8), textBlock],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Page brève affichée à la fin d'une étape : annonce l'étape suivante et
/// avance seule quand la barre est pleine.
class _StageIntroView extends StatefulWidget {
  const _StageIntroView({
    super.key,
    required this.completedStage,
    required this.nextStage,
    required this.totalStages,
    required this.score,
    required this.onDone,
  });

  final int completedStage;
  final int nextStage;
  final int totalStages;
  final int score;
  final VoidCallback onDone;

  @override
  State<_StageIntroView> createState() => _StageIntroViewState();
}

class _StageIntroViewState extends State<_StageIntroView>
    with SingleTickerProviderStateMixin {
  static const Duration _total = Duration(milliseconds: 2800);

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: _total,
  );

  Animation<double> _iv(double a, double b, Curve curve) =>
      CurvedAnimation(parent: _c, curve: Interval(a, b, curve: curve));

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) widget.onDone();
    });
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _slideFade(Animation<double> a, double dy, Widget child) {
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position:
            Tween<Offset>(begin: Offset(0, dy), end: Offset.zero).animate(a),
        child: child,
      ),
    );
  }

  Widget _diamond(int i, Animation<double> pulse) {
    final bool done = i < widget.completedStage;
    final bool next = i == widget.nextStage - 1;
    Widget d = Transform.rotate(
      angle: math.pi / 4,
      child: Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: next ? kAmber : (done ? kCrimson : Colors.transparent),
          border: Border.all(
            color: (done || next) ? kCrimson : kGoldDeep.withValues(alpha: 0.6),
            width: 1.5,
          ),
        ),
      ),
    );
    if (next) d = ScaleTransition(scale: pulse, child: d);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: d,
    );
  }

  @override
  Widget build(BuildContext context) {
    final Responsive r = Responsive.of(context);
    final bool wide = r.wide;
    final bool compact = r.compact;

    final badge = _iv(0.0, 0.2, Curves.elasticOut);
    final doneText = _iv(0.08, 0.28, Curves.easeOutCubic);
    final dots = _iv(0.22, 0.42, Curves.easeOutCubic);
    final pulse = Tween<double>(begin: 0.6, end: 1.35)
        .animate(_iv(0.4, 0.62, Curves.elasticOut));
    final title = _iv(0.4, 0.62, Curves.easeOutCubic);
    final sub = _iv(0.52, 0.74, Curves.easeOutCubic);

    final double seal = compact ? 60 : 72;

    final Widget sealBlock = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ScaleTransition(
          scale: badge,
          child: Container(
            width: seal,
            height: seal,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kOk,
              border: Border.all(color: kGoldBright, width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(Icons.check_rounded, size: seal * 0.58, color: kWhite),
          ),
        ),
        SizedBox(height: compact ? 8 : 14),
        _slideFade(
          doneText,
          0.3,
          Text(
            'DINGANA ${widget.completedStage} VITA!',
            textAlign: TextAlign.center,
            style: kDisplay(size: compact ? 12 : 14, color: kInk, spacing: 1.4),
          ),
        ),
      ],
    );

    final Widget infoBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        FadeTransition(
          opacity: dots,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < widget.totalStages; i++) _diamond(i, pulse),
            ],
          ),
        ),
        SizedBox(height: compact ? 8 : 18),
        const LambaDivider(),
        SizedBox(height: compact ? 8 : 14),
        _slideFade(
          title,
          0.3,
          Text(
            'DINGANA ${widget.nextStage}',
            textAlign: TextAlign.center,
            style: kDisplay(
              size: compact ? 28 : 34,
              color: kCrimson,
              height: 1.1,
              spacing: 2,
            ),
          ),
        ),
        const SizedBox(height: 6),
        _slideFade(
          sub,
          0.3,
          Text(
            'Isa ankehitriny: ${widget.score} \u2022 Vonona ve?',
            textAlign: TextAlign.center,
            style: kBody(size: compact ? 18 : 20, italic: true),
          ),
        ),
        SizedBox(height: compact ? 12 : 26),
        AnimatedBuilder(
          animation: _c,
          builder: (context, _) => ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: _c.value,
              minHeight: 6,
              backgroundColor: kGoldDeep.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation(kCrimson),
            ),
          ),
        ),
      ],
    );

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
              horizontal: compact ? 14 : 18, vertical: compact ? 8 : 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: wide ? 760 : 460),
            child: CarvedFrame(
              compact: compact,
              padding: EdgeInsets.all(compact ? 16 : 24),
              child: wide
                  ? Row(
                      children: [
                        SizedBox(width: 150, child: sealBlock),
                        const SizedBox(width: 16),
                        Expanded(child: infoBlock),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(child: sealBlock),
                        const SizedBox(height: 18),
                        infoBlock,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
