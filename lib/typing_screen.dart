import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TypingRecord {
  final String mode;
  final int wpm;
  final double accuracy;
  final int mistakes;
  final String timeLabel;

  TypingRecord({
    required this.mode,
    required this.wpm,
    required this.accuracy,
    required this.mistakes,
    required this.timeLabel,
  });
}

class TypingScreen extends StatefulWidget {
  const TypingScreen({super.key});

  @override
  State<TypingScreen> createState() => _TypingScreenState();
}

class _TypingScreenState extends State<TypingScreen> {
  final List<TypingRecord> _history = [];
  bool _soundEnabled = true;
  int _bestRushScore = 0;

  void _addRecord(TypingRecord record) {
    setState(() {
      _history.insert(0, record);
    });
  }

  void _updateBestRushScore(int score) {
    if (score > _bestRushScore) {
      setState(() {
        _bestRushScore = score;
      });
    }
  }

  int get _bestWpm {
    if (_history.isEmpty) return 0;
    return _history.map((e) => e.wpm).reduce(max);
  }

  double get _bestAccuracy {
    if (_history.isEmpty) return 0;
    return _history.map((e) => e.accuracy).reduce(max);
  }

  void _showHistorySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.68,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Typing History & Records',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_history.isNotEmpty)
                        TextButton.icon(
                          onPressed: () {
                            setState(() => _history.clear());
                            Navigator.pop(context);
                          },
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                          ),
                          label: const Text('Clear'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _summaryPill(
                          'Best Speed',
                          '$_bestWpm WPM',
                          const Color(0xFF4F46E5),
                          const Color(0xFFEEF2FF),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _summaryPill(
                          'Best Acc',
                          '${_bestAccuracy.toStringAsFixed(0)}%',
                          const Color(0xFF0D9488),
                          const Color(0xFFCCFBF1),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _summaryPill(
                          'Best Rush',
                          '$_bestRushScore',
                          const Color(0xFF7C3AED),
                          const Color(0xFFF3E8FF),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _history.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.insights_rounded,
                                  size: 48,
                                  color: Colors.grey.shade300,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Abhi tak koi test complete nahi hua hai.',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            itemCount: _history.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, index) {
                              final item = _history[index];
                              final isSsc = item.mode.startsWith('SSC');
                              return Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.grey.shade200,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 8,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: isSsc
                                                ? const Color(0xFF1E3A8A)
                                                : const Color(0xFF4F46E5),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.mode,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${item.timeLabel} • Mistakes: ${item.mistakes}',
                                              style: TextStyle(
                                                color: Colors.grey.shade600,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFEEF2FF),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Text(
                                            '${item.wpm} WPM',
                                            style: const TextStyle(
                                              color: Color(0xFF4F46E5),
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDCFCE7),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Text(
                                            '${item.accuracy.toStringAsFixed(0)}%',
                                            style: const TextStyle(
                                              color: Color(0xFF15803D),
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _summaryPill(String title, String value, Color color, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isCompact = size.width > size.height && size.height < 520;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5FB),
        appBar: AppBar(
          toolbarHeight: isCompact ? 44 : kToolbarHeight,
          foregroundColor: Colors.white,
          elevation: 2,
          titleSpacing: isCompact ? 0 : null,
          title: isCompact
              ? const SizedBox(
                  height: 44,
                  child: TabBar(
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white70,
                    indicatorColor: Color(0xFFFDE047),
                    indicatorWeight: 3,
                    dividerColor: Colors.transparent,
                    labelPadding: EdgeInsets.symmetric(horizontal: 6),
                    labelStyle: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                    unselectedLabelStyle: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    tabs: [
                      Tab(text: 'Speed Test'),
                      Tab(text: 'SSC Exam'),
                      Tab(text: 'Word Rush'),
                    ],
                  ),
                )
              : const Text(
                  'Typing Hub',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.4,
                  ),
                ),
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF3730A3),
                  Color(0xFF7C3AED),
                  Color(0xFF0D9488),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          actions: [
            IconButton(
              tooltip: _soundEnabled
                  ? 'Sound/Vibration ON'
                  : 'Sound/Vibration OFF',
              padding: EdgeInsets.all(isCompact ? 6 : 8),
              constraints: isCompact
                  ? const BoxConstraints(minWidth: 36, minHeight: 36)
                  : null,
              onPressed: () => setState(() => _soundEnabled = !_soundEnabled),
              icon: Icon(
                _soundEnabled
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                size: isCompact ? 20 : 24,
              ),
            ),
            IconButton(
              tooltip: 'Typing History & Best Scores',
              padding: EdgeInsets.all(isCompact ? 6 : 8),
              constraints: isCompact
                  ? const BoxConstraints(minWidth: 36, minHeight: 36)
                  : null,
              onPressed: _showHistorySheet,
              icon: Icon(Icons.history_rounded, size: isCompact ? 20 : 24),
            ),
          ],
          bottom: isCompact
              ? null
              : const TabBar(
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white70,
                  indicatorColor: Color(0xFFFDE047),
                  indicatorWeight: 3.5,
                  dividerColor: Colors.transparent,
                  tabs: [
                    Tab(icon: Icon(Icons.speed_rounded), text: 'Speed Test'),
                    Tab(
                      icon: Icon(Icons.assignment_turned_in_rounded),
                      text: 'SSC Exam',
                    ),
                    Tab(
                      icon: Icon(Icons.sports_esports_rounded),
                      text: 'Word Rush',
                    ),
                  ],
                ),
        ),
        body: TabBarView(
          children: [
            _TypingSpeedTab(
              soundEnabled: _soundEnabled,
              onComplete: _addRecord,
            ),
            _SscExamTab(soundEnabled: _soundEnabled, onComplete: _addRecord),
            _TypingGameTab(
              soundEnabled: _soundEnabled,
              bestScore: _bestRushScore,
              onNewBest: _updateBestRushScore,
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// TAB 1: COLORFUL TYPING SPEED TEST (RESPONSIVE + POLISHED)
// =========================================================
class _TypingSpeedTab extends StatefulWidget {
  final bool soundEnabled;
  final Function(TypingRecord) onComplete;

  const _TypingSpeedTab({required this.soundEnabled, required this.onComplete});

  @override
  State<_TypingSpeedTab> createState() => _TypingSpeedTabState();
}

class _TypingSpeedTabState extends State<_TypingSpeedTab> {
  final Random _random = Random();
  String _difficulty = 'Medium';
  String _targetText = '';
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  int _selectedDuration = 60;
  int _remainingSeconds = 60;
  double _fontSize = 20.0;
  Timer? _timer;
  bool _isRunning = false;
  bool _isFinished = false;

  int _wpm = 0;
  double _accuracy = 100.0;
  int _mistakes = 0;

  @override
  void initState() {
    super.initState();
    _pickText();
  }

  void _pickText() {
    final list = TypingData.speedTestParagraphs[_difficulty]!;
    if (list.length == 1) {
      _targetText = list.first;
      return;
    }
    String next;
    do {
      next = list[_random.nextInt(list.length)];
    } while (next == _targetText);
    _targetText = next;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _startTimer() {
    _isRunning = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_remainingSeconds <= 1) {
        _finishTest();
      } else {
        setState(() {
          _remainingSeconds--;
          _calculateStats(_controller.text);
        });
      }
    });
  }

  void _onTextChanged(String value) {
    if (_isFinished) return;
    if (!_isRunning && value.isNotEmpty) {
      _startTimer();
    }

    if (widget.soundEnabled && value.isNotEmpty) {
      final idx = value.length - 1;
      if (idx < _targetText.length && value[idx] != _targetText[idx]) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.selectionClick();
        SystemSound.play(SystemSoundType.click);
      }
    }

    setState(() {
      _calculateStats(value);
    });

    if (value.length >= _targetText.length) {
      _finishTest();
    }
  }

  void _calculateStats(String typed) {
    int correctChars = 0;
    int wrongChars = 0;

    for (int i = 0; i < typed.length; i++) {
      if (i < _targetText.length && typed[i] == _targetText[i]) {
        correctChars++;
      } else {
        wrongChars++;
      }
    }

    _mistakes = wrongChars;
    _accuracy = typed.isEmpty ? 100.0 : (correctChars / typed.length) * 100;

    final elapsedSeconds = _selectedDuration - _remainingSeconds;
    if (elapsedSeconds > 0) {
      final minutes = elapsedSeconds / 60.0;
      _wpm = ((correctChars / 5) / minutes).round();
    } else {
      _wpm = 0;
    }
  }

  void _finishTest() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isFinished = true;
      _remainingSeconds = _remainingSeconds == 1 ? 0 : _remainingSeconds;
      _calculateStats(_controller.text);
    });

    final now = TimeOfDay.now();
    widget.onComplete(
      TypingRecord(
        mode: 'Speed Test ($_difficulty)',
        wpm: _wpm,
        accuracy: _accuracy,
        mistakes: _mistakes,
        timeLabel:
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      ),
    );
  }

  void _resetTest({bool changeParagraph = false}) {
    _timer?.cancel();
    setState(() {
      if (changeParagraph) _pickText();
      _controller.clear();
      _remainingSeconds = _selectedDuration;
      _isRunning = false;
      _isFinished = false;
      _wpm = 0;
      _accuracy = 100.0;
      _mistakes = 0;
    });
    _focusNode.requestFocus();
  }

  List<TextSpan> _buildHighlightedText() {
    final typed = _controller.text;
    final spans = <TextSpan>[];

    for (int i = 0; i < _targetText.length; i++) {
      Color color = const Color(0xFF1E293B);
      Color? bgColor;
      TextDecoration? decoration;

      if (i < typed.length) {
        if (typed[i] == _targetText[i]) {
          color = const Color(0xFF15803D);
          bgColor = const Color(0xFFDCFCE7);
        } else {
          color = const Color(0xFFB91C1C);
          bgColor = const Color(0xFFFEE2E2);
          decoration = TextDecoration.underline;
        }
      } else if (i == typed.length && !_isFinished) {
        color = Colors.black;
        bgColor = const Color(0xFFFDE047);
        decoration = TextDecoration.underline;
      }

      spans.add(
        TextSpan(
          text: _targetText[i],
          style: TextStyle(
            fontSize: _fontSize,
            height: 1.65,
            letterSpacing: 0.35,
            color: color,
            backgroundColor: bgColor,
            decoration: decoration,
            decorationThickness: 2,
            fontWeight: i <= typed.length ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      );
    }
    return spans;
  }

  Widget _miniFontBtn(String label, VoidCallback? onTap) {
    return SizedBox(
      height: 32,
      width: 38,
      child: IconButton.filledTonal(
        padding: EdgeInsets.zero,
        onPressed: onTap,
        icon: Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLandscape = size.width > size.height;
    final progress = _targetText.isEmpty
        ? 0.0
        : (_controller.text.length / _targetText.length).clamp(0.0, 1.0);
    final diffColor = _difficulty == 'Easy'
        ? const Color(0xFF16A34A)
        : _difficulty == 'Medium'
        ? const Color(0xFF4F46E5)
        : const Color(0xFFDC2626);

    final difficultyRow = Row(
      children: ['Easy', 'Medium', 'Hard'].map((level) {
        final selected = _difficulty == level;
        final activeColor = level == 'Easy'
            ? const Color(0xFF16A34A)
            : level == 'Medium'
            ? const Color(0xFF4F46E5)
            : const Color(0xFFDC2626);
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: ChoiceChip(
              showCheckmark: false,
              visualDensity: isLandscape
                  ? VisualDensity.compact
                  : VisualDensity.standard,
              materialTapTargetSize: isLandscape
                  ? MaterialTapTargetSize.shrinkWrap
                  : MaterialTapTargetSize.padded,
              labelPadding: EdgeInsets.symmetric(
                horizontal: isLandscape ? 2 : 6,
              ),
              label: Center(
                child: Text(
                  level,
                  style: TextStyle(
                    fontSize: isLandscape ? 11 : 13,
                    fontWeight: FontWeight.bold,
                    color: selected ? Colors.white : Colors.black87,
                  ),
                ),
              ),
              selected: selected,
              selectedColor: activeColor,
              backgroundColor: Colors.white,
              side: BorderSide(
                color: selected ? activeColor : Colors.grey.shade300,
              ),
              onSelected: _isRunning
                  ? null
                  : (_) {
                      setState(() {
                        _difficulty = level;
                        _pickText();
                        _controller.clear();
                        _isFinished = false;
                      });
                    },
            ),
          ),
        );
      }).toList(),
    );

    final timerChips = Row(
      mainAxisSize: MainAxisSize.min,
      children: [30, 60, 120].map((sec) {
        final selected = _selectedDuration == sec;
        return Padding(
          padding: const EdgeInsets.only(right: 4),
          child: ChoiceChip(
            showCheckmark: false,
            visualDensity: isLandscape
                ? VisualDensity.compact
                : VisualDensity.standard,
            materialTapTargetSize: isLandscape
                ? MaterialTapTargetSize.shrinkWrap
                : MaterialTapTargetSize.padded,
            labelPadding: EdgeInsets.symmetric(horizontal: isLandscape ? 6 : 8),
            label: Text(
              '${sec}s',
              style: TextStyle(
                fontSize: isLandscape ? 11 : 13,
                fontWeight: FontWeight.w700,
                color: selected ? const Color(0xFF4338CA) : Colors.black87,
              ),
            ),
            selected: selected,
            selectedColor: const Color(0xFFEEF2FF),
            backgroundColor: Colors.white,
            side: BorderSide(
              color: selected ? const Color(0xFF4F46E5) : Colors.grey.shade300,
            ),
            onSelected: _isRunning
                ? null
                : (_) {
                    setState(() {
                      _selectedDuration = sec;
                      _remainingSeconds = sec;
                    });
                  },
          ),
        );
      }).toList(),
    );

    final statsRow = Row(
      children: [
        _colorStatCard(
          'Time',
          '${_remainingSeconds}s',
          const Color(0xFF4F46E5),
          const Color(0xFFEEF2FF),
          isLandscape,
        ),
        _colorStatCard(
          'WPM',
          '$_wpm',
          const Color(0xFF0D9488),
          const Color(0xFFCCFBF1),
          isLandscape,
        ),
        _colorStatCard(
          'Acc',
          '${_accuracy.toStringAsFixed(0)}%',
          const Color(0xFFD97706),
          const Color(0xFFFEF3C7),
          isLandscape,
        ),
        _colorStatCard(
          'Err',
          '$_mistakes',
          const Color(0xFFDC2626),
          const Color(0xFFFEE2E2),
          isLandscape,
        ),
      ],
    );

    final paragraphCard = Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: diffColor.withOpacity(0.28), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: diffColor.withOpacity(0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(12, isLandscape ? 6 : 10, 12, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: diffColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _difficulty.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: diffColor,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isFinished
                          ? 'Done'
                          : _isRunning
                          ? 'Typing...'
                          : 'Ready',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _isRunning
                            ? const Color(0xFF0D9488)
                            : Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${(progress * 100).round()}%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
          ClipRRect(
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: Colors.grey.shade200,
              color: diffColor,
            ),
          ),
          if (isLandscape)
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: RichText(
                  text: TextSpan(children: _buildHighlightedText()),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(16),
              child: RichText(
                text: TextSpan(children: _buildHighlightedText()),
              ),
            ),
        ],
      ),
    );

    final inputBox = TextField(
      controller: _controller,
      focusNode: _focusNode,
      enabled: !_isFinished,
      minLines: isLandscape ? 2 : 3,
      maxLines: isLandscape ? 3 : 4,
      style: TextStyle(fontSize: isLandscape ? 15 : 18, color: Colors.black87),
      autocorrect: false,
      enableSuggestions: false,
      onChanged: _onTextChanged,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        isDense: isLandscape,
        contentPadding: EdgeInsets.all(isLandscape ? 10 : 14),
        hintText: 'Yahan type karna shuru karo...',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: diffColor, width: 2),
        ),
      ),
    );

    if (isLandscape) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 3, child: paragraphCard),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    statsRow,
                    const SizedBox(height: 6),
                    inputBox,
                    if (_isFinished) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Done! $_wpm WPM • ${_accuracy.toStringAsFixed(0)}% • $_mistakes Err',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _resetTest(changeParagraph: false),
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text(
                              'Restart',
                              style: TextStyle(fontSize: 12),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF4F46E5),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                vertical: 6,
                                horizontal: 6,
                              ),
                              minimumSize: const Size(0, 32),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _resetTest(changeParagraph: true),
                            icon: const Icon(Icons.shuffle_rounded, size: 16),
                            label: const Text(
                              'New',
                              style: TextStyle(fontSize: 12),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                vertical: 6,
                                horizontal: 6,
                              ),
                              minimumSize: const Size(0, 32),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        _miniFontBtn(
                          'A-',
                          _fontSize > 14
                              ? () => setState(() => _fontSize -= 2)
                              : null,
                        ),
                        const SizedBox(width: 4),
                        _miniFontBtn(
                          'A+',
                          _fontSize < 32
                              ? () => setState(() => _fontSize += 2)
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    difficultyRow,
                    const SizedBox(height: 6),
                    Center(child: timerChips),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          difficultyRow,
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              timerChips,
              Row(
                children: [
                  _miniFontBtn(
                    'A-',
                    _fontSize > 14
                        ? () => setState(() => _fontSize -= 2)
                        : null,
                  ),
                  const SizedBox(width: 6),
                  _miniFontBtn(
                    'A+',
                    _fontSize < 32
                        ? () => setState(() => _fontSize += 2)
                        : null,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          statsRow,
          const SizedBox(height: 14),
          paragraphCard,
          const SizedBox(height: 14),
          inputBox,
          const SizedBox(height: 14),
          if (_isFinished) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  const Text(
                    'Test Complete! Saved to History',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Speed: $_wpm WPM  •  Accuracy: ${_accuracy.toStringAsFixed(1)}%  •  Mistakes: $_mistakes',
                    style: const TextStyle(fontSize: 13, color: Colors.white),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _resetTest(changeParagraph: false),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Restart'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F46E5),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _resetTest(changeParagraph: true),
                  icon: const Icon(Icons.shuffle_rounded),
                  label: const Text('New Text'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _colorStatCard(
    String label,
    String value,
    Color color,
    Color bg,
    bool compact,
  ) {
    return Expanded(
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: compact ? 2 : 4),
        padding: EdgeInsets.symmetric(
          vertical: compact ? 5 : 10,
          horizontal: 4,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(compact ? 8 : 14),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: compact ? 13 : 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: compact ? 9 : 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// TAB 2: SSC / RAILWAY OFFICIAL CBT EXAM MODE (6 PASSAGES)
// =========================================================
class _SscExamTab extends StatefulWidget {
  final bool soundEnabled;
  final Function(TypingRecord) onComplete;

  const _SscExamTab({required this.soundEnabled, required this.onComplete});

  @override
  State<_SscExamTab> createState() => _SscExamTabState();
}

class _SscExamTabState extends State<_SscExamTab> {
  int _passageIndex = 0;
  SscPassage get _currentPassage => TypingData.sscPassages[_passageIndex];

  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  int _examMinutes = 10;
  int _remainingSeconds = 600;
  bool _backspaceLocked = true;
  bool _isRunning = false;
  bool _isFinished = false;
  double _fontSize = 19.0;
  String _lastText = '';
  Timer? _timer;

  int _keystrokes = 0;
  int _mistakes = 0;
  int _netWpm = 0;
  double _errorPercent = 0.0;

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String _formatTime(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _nextPassage() {
    if (_isRunning) return;
    setState(() {
      _passageIndex = (_passageIndex + 1) % TypingData.sscPassages.length;
      _controller.clear();
      _lastText = '';
      _isFinished = false;
      _keystrokes = 0;
      _mistakes = 0;
      _netWpm = 0;
      _errorPercent = 0.0;
      _remainingSeconds = _examMinutes * 60;
    });
  }

  void _startExam() {
    _timer?.cancel();
    setState(() {
      _remainingSeconds = _examMinutes * 60;
      _isRunning = true;
      _isFinished = false;
      _controller.clear();
      _lastText = '';
      _keystrokes = 0;
      _mistakes = 0;
      _netWpm = 0;
      _errorPercent = 0.0;
    });
    _focusNode.requestFocus();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_remainingSeconds <= 1) {
        _submitExam();
      } else {
        setState(() {
          _remainingSeconds--;
          _calculateExamStats(_controller.text);
        });
      }
    });
  }

  void _onExamInput(String value) {
    if (!_isRunning || _isFinished) return;

    if (_backspaceLocked && value.length < _lastText.length) {
      if (widget.soundEnabled) HapticFeedback.heavyImpact();
      _controller.value = TextEditingValue(
        text: _lastText,
        selection: TextSelection.collapsed(offset: _lastText.length),
      );
      return;
    }

    if (value.length > _lastText.length) {
      _keystrokes++;
      if (widget.soundEnabled) {
        HapticFeedback.selectionClick();
        SystemSound.play(SystemSoundType.click);
      }
    }

    _lastText = value;
    setState(() {
      _calculateExamStats(value);
    });

    if (value.length >= _currentPassage.text.length) {
      _submitExam();
    }
  }

  void _calculateExamStats(String typed) {
    final target = _currentPassage.text;
    int correct = 0;
    int wrong = 0;
    for (int i = 0; i < typed.length; i++) {
      if (i < target.length && typed[i] == target[i]) {
        correct++;
      } else {
        wrong++;
      }
    }
    _mistakes = wrong;
    _errorPercent = typed.isEmpty ? 0.0 : (wrong / typed.length) * 100;

    final elapsed = (_examMinutes * 60) - _remainingSeconds;
    if (elapsed > 0) {
      final mins = elapsed / 60.0;
      _netWpm = max(0, (((correct - wrong) / 5) / mins).round());
    }
  }

  void _submitExam() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isFinished = true;
      _calculateExamStats(_controller.text);
    });

    final now = TimeOfDay.now();
    widget.onComplete(
      TypingRecord(
        mode: 'SSC Exam (${_examMinutes}m • P${_passageIndex + 1})',
        wpm: _netWpm,
        accuracy: max(0, 100 - _errorPercent),
        mistakes: _mistakes,
        timeLabel:
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLandscape = size.width > size.height;
    final progress = (_controller.text.length / _currentPassage.text.length)
        .clamp(0.0, 1.0);

    final headerBar = Container(
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: isLandscape ? 6 : 10,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A8A), Color(0xFF1D4ED8)],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SSC DEST / CBT • Passage ${_passageIndex + 1}/${TypingData.sscPassages.length}',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: isLandscape ? 11 : 13,
                  ),
                ),
                Text(
                  _currentPassage.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: isLandscape ? 10 : 12,
                  ),
                ),
              ],
            ),
          ),
          if (!_isRunning)
            IconButton(
              tooltip: 'Next SSC Passage',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: _nextPassage,
              icon: const Icon(Icons.skip_next_rounded, color: Colors.white),
            ),
          const SizedBox(width: 4),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isLandscape ? 10 : 12,
              vertical: isLandscape ? 4 : 6,
            ),
            decoration: BoxDecoration(
              color: _remainingSeconds < 60
                  ? Colors.red
                  : const Color(0xFFFDE047),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _formatTime(_remainingSeconds),
              style: TextStyle(
                fontSize: isLandscape ? 14 : 17,
                fontWeight: FontWeight.bold,
                color: _remainingSeconds < 60 ? Colors.white : Colors.black,
              ),
            ),
          ),
        ],
      ),
    );

    final metricsRow = Row(
      children: [
        _examStat('Keys', '$_keystrokes', const Color(0xFF1E3A8A), isLandscape),
        _examStat('Net WPM', '$_netWpm', const Color(0xFF0D9488), isLandscape),
        _examStat(
          'Error %',
          '${_errorPercent.toStringAsFixed(1)}%',
          _errorPercent > 5 ? Colors.red : const Color(0xFFD97706),
          isLandscape,
        ),
      ],
    );

    final passageBox = Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1E3A8A), width: 1.5),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: Colors.amber.shade100,
              color: const Color(0xFF1E3A8A),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(isLandscape ? 12 : 16),
              child: Text(
                _currentPassage.text,
                style: TextStyle(
                  fontSize: _fontSize,
                  height: 1.6,
                  color: const Color(0xFF111827),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    final inputBox = TextField(
      controller: _controller,
      focusNode: _focusNode,
      enabled: _isRunning && !_isFinished,
      minLines: isLandscape ? 2 : 4,
      maxLines: isLandscape ? 3 : 6,
      style: TextStyle(fontSize: isLandscape ? 15 : 18, height: 1.4),
      autocorrect: false,
      enableSuggestions: false,
      onChanged: _onExamInput,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        isDense: isLandscape,
        contentPadding: EdgeInsets.all(isLandscape ? 10 : 14),
        hintText: _isRunning
            ? (_backspaceLocked
                  ? 'Backspace LOCKED hai — carefully type karo...'
                  : 'Type passage here...')
            : 'Start Exam dabao...',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF1E3A8A), width: 2),
        ),
      ),
    );

    final actionButtons = Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _isRunning ? null : _startExam,
            icon: Icon(
              Icons.play_circle_fill_rounded,
              size: isLandscape ? 16 : 20,
            ),
            label: Text(
              _isFinished ? 'Retake' : 'Start Exam',
              style: TextStyle(fontSize: isLandscape ? 12 : 14),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(vertical: isLandscape ? 8 : 13),
              minimumSize: isLandscape ? const Size(0, 34) : null,
              tapTargetSize: isLandscape
                  ? MaterialTapTargetSize.shrinkWrap
                  : MaterialTapTargetSize.padded,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
        if (_isRunning) ...[
          const SizedBox(width: 8),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _submitExam,
              icon: Icon(
                Icons.check_circle_rounded,
                size: isLandscape ? 16 : 20,
              ),
              label: Text(
                'Submit',
                style: TextStyle(fontSize: isLandscape ? 12 : 14),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: isLandscape ? 8 : 13),
                minimumSize: isLandscape ? const Size(0, 34) : null,
                tapTargetSize: isLandscape
                    ? MaterialTapTargetSize.shrinkWrap
                    : MaterialTapTargetSize.padded,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ],
    );

    final controlsStrip = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 4,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [10, 15].map((m) {
            return Padding(
              padding: const EdgeInsets.only(right: 4),
              child: ChoiceChip(
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                label: Text(
                  '${m}m',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                selected: _examMinutes == m,
                onSelected: _isRunning
                    ? null
                    : (_) => setState(() {
                        _examMinutes = m;
                        _remainingSeconds = m * 60;
                      }),
              ),
            );
          }).toList(),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _backspaceLocked
                    ? const Color(0xFFFEE2E2)
                    : const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _backspaceLocked ? 'BS LOCKED' : 'BS ON',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: _backspaceLocked
                      ? const Color(0xFFB91C1C)
                      : const Color(0xFF15803D),
                ),
              ),
            ),
            Transform.scale(
              scale: 0.78,
              child: Switch(
                value: _backspaceLocked,
                activeColor: const Color(0xFFDC2626),
                onChanged: _isRunning
                    ? null
                    : (v) => setState(() => _backspaceLocked = v),
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 30,
              width: 34,
              child: IconButton.filledTonal(
                padding: EdgeInsets.zero,
                onPressed: _fontSize > 14
                    ? () => setState(() => _fontSize -= 2)
                    : null,
                icon: const Text(
                  'A-',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(width: 4),
            SizedBox(
              height: 30,
              width: 34,
              child: IconButton.filledTonal(
                padding: EdgeInsets.zero,
                onPressed: _fontSize < 30
                    ? () => setState(() => _fontSize += 2)
                    : null,
                icon: const Text(
                  'A+',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ],
    );

    final resultCard = Container(
      padding: EdgeInsets.all(isLandscape ? 8 : 14),
      decoration: BoxDecoration(
        color: _errorPercent <= 5 && _netWpm >= 30
            ? const Color(0xFFDCFCE7)
            : const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _errorPercent <= 5 && _netWpm >= 30
              ? Colors.green
              : Colors.red,
        ),
      ),
      child: Text(
        _errorPercent <= 5 && _netWpm >= 30
            ? 'QUALIFIED! $_netWpm WPM • Err ${_errorPercent.toStringAsFixed(1)}%'
            : 'NEEDS PRACTICE • $_netWpm WPM • Err ${_errorPercent.toStringAsFixed(1)}%',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: isLandscape ? 12 : 14,
          fontWeight: FontWeight.bold,
          color: _errorPercent <= 5 && _netWpm >= 30
              ? const Color(0xFF15803D)
              : const Color(0xFFB91C1C),
        ),
      ),
    );

    if (isLandscape) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  headerBar,
                  const SizedBox(height: 6),
                  Expanded(child: passageBox),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    metricsRow,
                    const SizedBox(height: 6),
                    inputBox,
                    const SizedBox(height: 6),
                    actionButtons,
                    const SizedBox(height: 6),
                    controlsStrip,
                    if (_isFinished) ...[const SizedBox(height: 6), resultCard],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          headerBar,
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: controlsStrip,
          ),
          const SizedBox(height: 10),
          metricsRow,
          const SizedBox(height: 12),
          SizedBox(height: 210, child: passageBox),
          const SizedBox(height: 12),
          inputBox,
          const SizedBox(height: 12),
          if (_isFinished) ...[resultCard, const SizedBox(height: 12)],
          actionButtons,
        ],
      ),
    );
  }

  Widget _examStat(String label, String value, Color color, bool compact) {
    return Expanded(
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: compact ? 2 : 4),
        padding: EdgeInsets.symmetric(vertical: compact ? 5 : 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(compact ? 8 : 12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: compact ? 13 : 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: compact ? 9 : 11,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// TAB 3: WORD RUSH TYPING GAME (280 WORDS + HARD MODE + POLISH)
// =========================================================
class _TypingGameTab extends StatefulWidget {
  final bool soundEnabled;
  final int bestScore;
  final ValueChanged<int> onNewBest;

  const _TypingGameTab({
    required this.soundEnabled,
    required this.bestScore,
    required this.onNewBest,
  });

  @override
  State<_TypingGameTab> createState() => _TypingGameTabState();
}

class _TypingGameTabState extends State<_TypingGameTab> {
  final Random _random = Random();
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  String _mode = 'All'; // Easy, Medium, Hard, All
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

    // Word length aur level ke hisaab se fair dynamic timer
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
        ((_wordTimeLeft.clamp(0.0, 1.0) * _wordDurationMs) / 1000);

    // Long hard words ko automatically slightly smaller font do taaki overflow na ho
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
            color: const Color(0xFF6D28D9).withOpacity(0.22),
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
                  color: Colors.white.withOpacity(0.18),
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
              : activeTierColor.withOpacity(0.45),
          width: 2.2,
        ),
        boxShadow: [
          BoxShadow(
            color: activeTierColor.withOpacity(0.12),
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
                  color: activeTierColor.withOpacity(0.12),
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
                  border: Border.all(
                    color: _tierColor(_mode).withOpacity(0.22),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _tierColor(_mode).withOpacity(0.08),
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

class SscPassage {
  final String title;
  final String text;

  const SscPassage({required this.title, required this.text});
}

class TypingData {
  // 15 Speed Test Paragraphs (5 Easy, 5 Medium, 5 Hard)
  static const Map<String, List<String>> speedTestParagraphs = {
    'Easy': [
      "the sun rises in the east and sets in the west every single day with a bright golden light across the clear blue sky",
      "good habits take time to build but once you practice every morning your speed and focus grow faster than you expect",
      "learning to type without looking at the keyboard saves hours of effort and makes every computer task feel smooth and easy",
      "a calm mind makes better decisions when time is short so breathe deeply keep your hands steady and focus on one word at a time",
      "reading books and solving small puzzles daily keeps your mind active sharp and ready for any new challenge that comes your way",
    ],
    'Medium': [
      "Consistency is the key to mastering any skill in life. Whether you are learning to code, preparing for competitive exams, or improving your typing speed, daily practice builds strong muscle memory.",
      "Patna is one of the oldest continuously inhabited cities in the world, located on the southern bank of the river Ganga. It has a rich history of education, culture, and administration.",
      "Good software is not just about writing code that works today; it is about writing clean, modular code that is easy to debug and improve tomorrow. Always test edge cases carefully.",
      "Digital payments have transformed everyday commerce across towns and villages in India. Small shopkeepers and students can now send and receive money within seconds using a smartphone.",
      "Success in competitive examinations rarely depends on a single marathon study session. Instead, steady revision, honest mock tests, and timely analysis of mistakes produce reliable results.",
    ],
    'Hard': [
      "In 2026, SSC CGL & RRB NTPC exams require 35 WPM (10,500 KDPH) with <5% error! Practice symbols like @, #, %, & numbers (0-9) daily.",
      "Server latency dropped by 42.8% after moving /api/v2/quiz?limit=100 to Node.js v22; CPU usage stayed under 18.5% during peak traffic!",
      "Order #8492-IN: Total = Rs. 1,499.50 (incl. 18% GST). Please verify email_id@domain.in & PIN: 800001 before 06:30 PM!",
      "Config check: MAX_RETRY=5, TIMEOUT_MS=3500, HOST='127.0.0.1:8080'. If status != 200 (OK), log error_code [ERR_404] & retry!",
      "Quarterly target: Q1 (+12.4%), Q2 (+19.0%), Q3 (+7.8%) -> Annual average growth ~13.06%; net savings reached Rs. 4,85,200/-!",
    ],
  };

  // 6 Realistic SSC DEST / CBT Exam Passages
  static const List<SscPassage> sscPassages = [
    SscPassage(
      title: 'Constitution of India',
      text: "The Constitution of India is the supreme law of the country. It lays down the framework defining fundamental political principles, establishes the structure, procedures, powers, and duties of government institutions, and sets out fundamental rights, directive principles, and the duties of citizens. It is the longest written constitution of any sovereign country in the world. Public administration plays a vital role in implementing government policies effectively across rural and urban regions. Transparency, accountability, and digital governance have significantly improved public service delivery in recent years. Citizens can now access essential services online with greater speed and accuracy than ever before.",
    ),
    SscPassage(
      title: 'Digital Payments & UPI',
      text: "Digital infrastructure has brought a remarkable shift in the Indian economy over the past decade. The Unified Payments Interface allows instant bank to bank transfers around the clock using simple mobile applications. From major metropolitan markets to small rural tea stalls, QR codes have become an everyday part of financial transactions. This rapid adoption has increased transparency, reduced the dependence on physical cash, and encouraged millions of first time users to join the formal banking system. At the same time, citizens must remain careful about online safety by never sharing passwords or one time passcodes with unknown callers.",
    ),
    SscPassage(
      title: 'ISRO & Space Science',
      text: "The Indian Space Research Organisation has earned global respect for executing complex space missions at highly economical costs. Over the years, scientists and engineers have developed reliable launch vehicles that carry communication satellites, weather monitors, and deep space probes into orbit. Accurate satellite data supports farmers with rainfall forecasts, assists disaster management teams during cyclones, and strengthens navigation services across the subcontinent. Through steady innovation and teamwork, India continues to expand its capabilities in lunar exploration, solar research, and human spaceflight programs, inspiring young students to pursue careers in science and engineering.",
    ),
    SscPassage(
      title: 'Environmental Conservation',
      text: "Protecting the natural environment is essential for sustainable economic progress and public health. Rapid urbanization, unchecked deforestation, and rising industrial emissions have placed heavy pressure on rivers, air quality, and fertile soil. Governments and local communities must work together to promote renewable energy sources such as solar and wind power while improving public transport networks. Simple daily habits like conserving electricity, reducing single use plastics, harvesting rainwater, and planting native trees create a meaningful difference over time. Future generations depend on the responsible choices that societies make today regarding clean air and water.",
    ),
    SscPassage(
      title: 'Education & Skill Growth',
      text: "Quality education builds the foundation of a productive and confident society. Alongside theoretical knowledge from textbooks, modern workplaces increasingly value practical skills such as problem solving, clear communication, digital literacy, and teamwork. Public libraries, online courses, and vocational training centers have made learning opportunities far more accessible to youth from diverse economic backgrounds. Students who cultivate disciplined study routines, ask thoughtful questions, and adapt to emerging technologies are better prepared for evolving career paths. Continuous learning throughout life enables individuals to remain capable and contribute positively to their communities.",
    ),
    SscPassage(
      title: 'Public Administration',
      text: "Efficient public administration serves as the bridge between policy formulation and real impact on the ground. Civil servants and clerical staff manage official records, coordinate departmental budgets, verify citizen applications, and ensure that welfare schemes reach intended beneficiaries without delay. Accurate documentation, timely correspondence, and strict adherence to established rules keep government offices functioning smoothly. With the introduction of electronic file systems and online grievance portals, processing speeds have increased substantially while paperwork has declined. Honesty, patience, and attention to detail remain the defining qualities of dependable public service.",
    ),
  ];

  // 280 Word Rush Words (80 Easy + 80 Medium + 120 Hard)
  static const Map<String, List<String>> wordRushWords = {
    'Easy': [
      'apple',
      'river',
      'cloud',
      'smart',
      'focus',
      'light',
      'speed',
      'sound',
      'green',
      'peace',
      'brain',
      'music',
      'plant',
      'table',
      'chair',
      'water',
      'smile',
      'clock',
      'train',
      'watch',
      'bread',
      'dream',
      'earth',
      'flame',
      'glass',
      'heart',
      'house',
      'image',
      'juice',
      'knife',
      'lemon',
      'money',
      'night',
      'ocean',
      'paper',
      'quiet',
      'radio',
      'stone',
      'tiger',
      'voice',
      'wheel',
      'world',
      'youth',
      'zebra',
      'beach',
      'dance',
      'fruit',
      'guide',
      'happy',
      'lunch',
      'month',
      'north',
      'paint',
      'quick',
      'round',
      'sharp',
      'solid',
      'stage',
      'storm',
      'sweet',
      'track',
      'trust',
      'under',
      'valid',
      'wheat',
      'clear',
      'brave',
      'clean',
      'fresh',
      'magic',
      'power',
      'shift',
      'space',
      'stack',
      'start',
      'study',
      'think',
      'today',
      'value',
      'write',
    ],
    'Medium': [
      'flutter',
      'python',
      'server',
      'coding',
      'mobile',
      'screen',
      'button',
      'router',
      'memory',
      'stream',
      'widget',
      'future',
      'object',
      'string',
      'binary',
      'syntax',
      'kernel',
      'branch',
      'commit',
      'deploy',
      'render',
      'socket',
      'buffer',
      'cookie',
      'layout',
      'design',
      'search',
      'filter',
      'matrix',
      'vector',
      'thread',
      'docker',
      'laptop',
      'signal',
      'cursor',
      'network',
      'backend',
      'hosting',
      'package',
      'storage',
      'profile',
      'gravity',
      'battery',
      'browser',
      'capital',
      'channel',
      'climate',
      'college',
      'comfort',
      'compare',
      'connect',
      'context',
      'control',
      'counter',
      'culture',
      'current',
      'default',
      'desktop',
      'digital',
      'display',
      'dynamic',
      'element',
      'feature',
      'finance',
      'freedom',
      'history',
      'horizon',
      'journal',
      'justice',
      'keyboard',
      'library',
      'machine',
      'manager',
      'message',
      'mission',
      'monitor',
      'morning',
      'natural',
      'optical',
      'project',
    ],
    'Hard': [
      'accommodate',
      'achievement',
      'acknowledge',
      'acquisition',
      'administration',
      'algorithmic',
      'ambiguous',
      'anniversary',
      'architecture',
      'authentication',
      'authorization',
      'autonomous',
      'availability',
      'bureaucracy',
      'camouflage',
      'catastrophe',
      'characteristic',
      'chronological',
      'circumstance',
      'collaboration',
      'commissioner',
      'communication',
      'compatibility',
      'comprehensive',
      'compression',
      'concatenation',
      'concentration',
      'configuration',
      'congratulations',
      'conscientious',
      'consciousness',
      'consequence',
      'consistency',
      'constitutional',
      'contemporary',
      'contradiction',
      'correspondence',
      'cryptography',
      'cybersecurity',
      'decomposition',
      'demonstration',
      'deprecated',
      'determination',
      'development',
      'differentiate',
      'documentation',
      'encyclopedia',
      'entrepreneur',
      'environment',
      'equilibrium',
      'establishment',
      'exaggeration',
      'exceptionally',
      'extraordinary',
      'functionality',
      'fundamental',
      'globalization',
      'governance',
      'hallucination',
      'hierarchical',
      'hyperparameter',
      'implementation',
      'independence',
      'infrastructure',
      'initialization',
      'instrumentation',
      'intelligence',
      'interference',
      'international',
      'interpretation',
      'investigation',
      'jurisdiction',
      'knowledgeable',
      'maintenance',
      'maneuvering',
      'mathematics',
      'measurement',
      'methodology',
      'microcontroller',
      'microservices',
      'miscellaneous',
      'mischievous',
      'multithreading',
      'notification',
      'observability',
      'optimization',
      'orchestration',
      'organization',
      'parliamentary',
      'perseverance',
      'phenomenon',
      'philosophical',
      'polymorphism',
      'prerequisite',
      'pronunciation',
      'psychological',
      'qualification',
      'questionnaire',
      'reconnaissance',
      'recommendation',
      'reconciliation',
      'refrigerator',
      'responsibility',
      'revolutionary',
      'serialization',
      'simultaneously',
      'sophisticated',
      'specification',
      'standardization',
      'sustainability',
      'synchronization',
      'technological',
      'temperature',
      'thermodynamics',
      'transparency',
      'troubleshooting',
      'unbelievable',
      'unfortunately',
      'virtualization',
      'vulnerability',
    ],
  };

  static List<String> allWordRushWords() {
    return [
      ...wordRushWords['Easy']!,
      ...wordRushWords['Medium']!,
      ...wordRushWords['Hard']!,
    ];
  }
}
