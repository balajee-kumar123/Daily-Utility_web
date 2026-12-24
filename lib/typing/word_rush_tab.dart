import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'typing_data.dart';

class WordRushTab extends StatefulWidget {
  final bool soundEnabled;
  final int bestScore;
  final ValueChanged<int> onNewBest;

  const WordRushTab({
    super.key,
    required this.soundEnabled,
    required this.bestScore,
    required this.onNewBest,
  });

  @override
  State<WordRushTab> createState() => _WordRushTabState();
}

class _WordRushTabState extends State<WordRushTab> {
  final Random _random = Random();
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  String _mode = 'All';
  String _currentWord = '';
  String _currentWordTier = 'Medium';

  int _score = 0;
  int _wordsCleared = 0;
  int _streak = 0;
  int _lives = 3;
  double _wordTimeLeft = 1.0;
  int _wordDurationMs = 5000;

  bool _isPlaying = false;
  bool _isGameOver = false;
  bool _flashSuccess = false;
  bool _flashError = false;
  Timer? _gameTimer;
  Timer? _flashTimer;

  int get _level => (_wordsCleared ~/ 5) + 1;

  Color _tierColor(String tier) {
    switch (tier) {
      case 'Easy':
        return const Color(0xFF16A34A);
      case 'Medium':
        return const Color(0xFF4F46E5);
      case 'Hard':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFF7C3AED);
    }
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _flashTimer?.cancel();
    _inputController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _triggerFlash({required bool success}) {
    _flashTimer?.cancel();
    setState(() {
      _flashSuccess = success;
      _flashError = !success;
    });
    _flashTimer = Timer(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      setState(() {
        _flashSuccess = false;
        _flashError = false;
      });
    });
  }

  void _startGame() {
    _gameTimer?.cancel();
    setState(() {
      _score = 0;
      _wordsCleared = 0;
      _streak = 0;
      _lives = 3;
      _isPlaying = true;
      _isGameOver = false;
      _flashSuccess = false;
      _flashError = false;
      _inputController.clear();
      _pickNextWord();
    });
    _focusNode.requestFocus();
    _startWordTimer();
  }

  void _stopGame() {
    _gameTimer?.cancel();
    setState(() {
      _isPlaying = false;
      _isGameOver = false;
      _inputController.clear();
    });
  }

  void _pickNextWord() {
    String selectedTier;
    if (_mode == 'All') {
      const tiers = ['Easy', 'Medium', 'Hard'];
      selectedTier = tiers[_random.nextInt(tiers.length)];
    } else {
      selectedTier = _mode;
    }

    final list = TypingData.wordRushWords[selectedTier]!;
    String next;
    do {
      next = list[_random.nextInt(list.length)];
    } while (next == _currentWord && list.length > 1);

    _currentWord = next;
    _currentWordTier = selectedTier;

    final extraLetters = max(0, _currentWord.length - 6);
    final baseMs = selectedTier == 'Hard'
        ? 5800
        : selectedTier == 'Medium'
        ? 4600
        : 3800;
    final levelPenalty = (_level - 1) * 260;
    _wordDurationMs = max(2100, baseMs + (extraLetters * 320) - levelPenalty);
    _wordTimeLeft = 1.0;
  }

  void _startWordTimer() {
    _gameTimer?.cancel();
    const tickMs = 50;
    _gameTimer = Timer.periodic(const Duration(milliseconds: tickMs), (timer) {
      if (!mounted) return;
      setState(() {
        _wordTimeLeft -= tickMs / _wordDurationMs;
        if (_wordTimeLeft <= 0) {
          if (widget.soundEnabled) HapticFeedback.heavyImpact();
          _lives--;
          _streak = 0;
          _inputController.clear();
          _triggerFlash(success: false);
          if (_lives <= 0) {
            _endGame();
          } else {
            _pickNextWord();
          }
        }
      });
    });
  }

  void _onGameInput(String value) {
    if (!_isPlaying) return;
    final trimmed = value.trim().toLowerCase();

    if (trimmed.isNotEmpty) {
      final isPrefixValid = _currentWord.startsWith(trimmed);
      if (!isPrefixValid && widget.soundEnabled) {
        HapticFeedback.heavyImpact();
      } else if (widget.soundEnabled) {
        HapticFeedback.selectionClick();
      }
    }

    if (trimmed == _currentWord) {
      if (widget.soundEnabled) SystemSound.play(SystemSoundType.click);
      final basePts = _currentWordTier == 'Hard'
          ? 25
          : _currentWordTier == 'Medium'
          ? 15
          : 10;
      setState(() {
        _streak++;
        _wordsCleared++;
        _score += basePts + min(_streak * 2, 24);
        widget.onNewBest(_score);
        _inputController.clear();
        _pickNextWord();
      });
      _triggerFlash(success: true);
    } else {
      setState(() {});
    }
  }

  void _endGame() {
    _gameTimer?.cancel();
    setState(() {
      _isPlaying = false;
      _isGameOver = true;
    });
  }

  List<TextSpan> _buildGameWordSpans(double fontSize) {
    final typed = _inputController.text.trim().toLowerCase();
    return List.generate(_currentWord.length, (i) {
      Color color = const Color(0xFF1E293B);
      Color? bg;
      if (i < typed.length) {
        if (typed[i] == _currentWord[i]) {
          color = const Color(0xFF15803D);
          bg = const Color(0xFFDCFCE7);
        } else {
          color = const Color(0xFFB91C1C);
          bg = const Color(0xFFFEE2E2);
        }
      } else if (i == typed.length) {
        bg = const Color(0xFFFDE047);
      }
      return TextSpan(
        text: _currentWord[i],
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.8,
          color: color,
          backgroundColor: bg,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLandscape = size.width > size.height;
    final typed = _inputController.text.trim().toLowerCase();
    final hasMismatch = typed.isNotEmpty && !_currentWord.startsWith(typed);
    final activeTierColor = _tierColor(_currentWordTier);
    final secondsLeft =
        (_wordTimeLeft.clamp(0.0, 1.0) * _wordDurationMs) / 1000;

    final wordFontSize = isLandscape
        ? (_currentWord.length >= 13
              ? 21.0
              : _currentWord.length >= 10
              ? 25.0
              : 30.0)
        : (_currentWord.length >= 13
              ? 26.0
              : _currentWord.length >= 10
              ? 31.0
              : 38.0);

    final topBar = Container(
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: isLandscape ? 7 : 12,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6D28D9), Color(0xFF4F46E5), Color(0xFF0F766E)],
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6D28D9).withAlpha(56),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                'Score: $_score',
                style: TextStyle(
                  fontSize: isLandscape ? 14 : 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(46),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'LVL $_level',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          Text(
            '🔥 $_streak',
            style: TextStyle(
              fontSize: isLandscape ? 13 : 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFFDE047),
            ),
          ),
          Text(
            'Best: ${widget.bestScore}',
            style: TextStyle(
              fontSize: isLandscape ? 12 : 13,
              fontWeight: FontWeight.w600,
              color: Colors.white70,
            ),
          ),
          Row(
            children: List.generate(
              3,
              (i) => Icon(
                i < _lives
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: const Color(0xFFFCA5A5),
                size: isLandscape ? 18 : 22,
              ),
            ),
          ),
        ],
      ),
    );

    final modeSelector = Row(
      children: ['All', 'Easy', 'Medium', 'Hard'].map((m) {
        final selected = _mode == m;
        final c = _tierColor(m);
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: ChoiceChip(
              showCheckmark: false,
              visualDensity: isLandscape
                  ? VisualDensity.compact
                  : VisualDensity.standard,
              materialTapTargetSize: isLandscape
                  ? MaterialTapTargetSize.shrinkWrap
                  : MaterialTapTargetSize.padded,
              labelPadding: EdgeInsets.zero,
              label: Center(
                child: Text(
                  m,
                  style: TextStyle(
                    fontSize: isLandscape ? 11 : 13,
                    fontWeight: FontWeight.bold,
                    color: selected ? Colors.white : Colors.black87,
                  ),
                ),
              ),
              selected: selected,
              selectedColor: c,
              backgroundColor: Colors.white,
              side: BorderSide(color: selected ? c : Colors.grey.shade300),
              onSelected: _isPlaying ? null : (_) => setState(() => _mode = m),
            ),
          ),
        );
      }).toList(),
    );

    final startButton = ElevatedButton.icon(
      onPressed: _startGame,
      icon: const Icon(Icons.play_arrow_rounded),
      label: Text(
        _isGameOver ? 'Play Again' : 'Start Game',
        style: TextStyle(
          fontSize: isLandscape ? 14 : 16,
          fontWeight: FontWeight.bold,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: _tierColor(_mode),
        foregroundColor: Colors.white,
        padding: EdgeInsets.symmetric(
          horizontal: isLandscape ? 22 : 34,
          vertical: isLandscape ? 11 : 15,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );

    final progressBar = Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: _wordTimeLeft.clamp(0.0, 1.0),
              minHeight: isLandscape ? 9 : 11,
              backgroundColor: Colors.grey.shade300,
              color: _wordTimeLeft < 0.3
                  ? const Color(0xFFDC2626)
                  : _wordTimeLeft < 0.55
                  ? const Color(0xFFD97706)
                  : const Color(0xFF0D9488),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 40,
          child: Text(
            '${secondsLeft.toStringAsFixed(1)}s',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: _wordTimeLeft < 0.3
                  ? const Color(0xFFDC2626)
                  : Colors.black87,
            ),
          ),
        ),
        if (_isPlaying) ...[
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Stop Game',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            onPressed: _stopGame,
            icon: const Icon(
              Icons.stop_circle_outlined,
              size: 20,
              color: Colors.black54,
            ),
          ),
        ],
      ],
    );

    final wordCard = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: EdgeInsets.symmetric(
        horizontal: isLandscape ? 16 : 20,
        vertical: isLandscape ? 12 : 20,
      ),
      decoration: BoxDecoration(
        color: _flashSuccess
            ? const Color(0xFFECFDF5)
            : (_flashError || hasMismatch)
            ? const Color(0xFFFEF2F2)
            : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _flashSuccess
              ? const Color(0xFF16A34A)
              : (_flashError || hasMismatch)
              ? const Color(0xFFDC2626)
              : activeTierColor.withAlpha(115),
          width: 2.2,
        ),
        boxShadow: [
          BoxShadow(
            color: activeTierColor.withAlpha(30),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: activeTierColor.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _currentWordTier.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: activeTierColor,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${_currentWord.length} letters',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
            ],
          ),
          SizedBox(height: isLandscape ? 6 : 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: RichText(
              text: TextSpan(children: _buildGameWordSpans(wordFontSize)),
            ),
          ),
        ],
      ),
    );

    final gameInput = TextField(
      controller: _inputController,
      focusNode: _focusNode,
      autocorrect: false,
      enableSuggestions: false,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: isLandscape ? 19 : 22,
        fontWeight: FontWeight.w600,
        color: hasMismatch ? const Color(0xFFDC2626) : Colors.black87,
      ),
      onChanged: _onGameInput,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        isDense: isLandscape,
        contentPadding: EdgeInsets.all(isLandscape ? 12 : 16),
        hintText: 'Type the word fast...',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: hasMismatch ? const Color(0xFFDC2626) : activeTierColor,
            width: 2.2,
          ),
        ),
      ),
    );

    if (isLandscape) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            topBar,
            const SizedBox(height: 8),
            if (!_isPlaying) ...[
              modeSelector,
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isGameOver
                          ? Icons.sentiment_dissatisfied_rounded
                          : Icons.rocket_launch_rounded,
                      size: 46,
                      color: _tierColor(_mode),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isGameOver
                                ? 'Game Over! Score: $_score • Words: $_wordsCleared'
                                : 'Word Rush • ${TypingData.allWordRushWords().length} Words',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Mode: $_mode — Hard words par +25 points & extra timer!',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    startButton,
                  ],
                ),
              ),
            ] else ...[
              progressBar,
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(flex: 3, child: wordCard),
                  const SizedBox(width: 10),
                  Expanded(flex: 2, child: gameInput),
                ],
              ),
            ],
          ],
        ),
      );
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            topBar,
            const SizedBox(height: 20),
            if (!_isPlaying) ...[
              modeSelector,
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 28,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: _tierColor(_mode).withAlpha(56)),
                  boxShadow: [
                    BoxShadow(
                      color: _tierColor(_mode).withAlpha(20),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Icon(
                      _isGameOver
                          ? Icons.sentiment_dissatisfied_rounded
                          : Icons.rocket_launch_rounded,
                      size: 68,
                      color: _tierColor(_mode),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _isGameOver
                          ? 'Game Over! Score: $_score'
                          : 'Word Rush Challenge',
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isGameOver
                          ? 'Aapne $_wordsCleared words clear kiye (Level $_level).'
                          : '280 words ready! Easy (10), Medium (15), aur Hard (25 pts).\nMode chuno aur speed badhao!',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black54,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 22),
                    startButton,
                  ],
                ),
              ),
            ] else ...[
              progressBar,
              const SizedBox(height: 24),
              wordCard,
              const SizedBox(height: 22),
              gameInput,
            ],
          ],
        ),
      ),
    );
  }
}
