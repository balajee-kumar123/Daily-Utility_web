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

  void _addRecord(TypingRecord record) {
    setState(() {
      _history.insert(0, record);
    });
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
          initialChildSize: 0.65,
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
                  const Text(
                    'Typing History & Records',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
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
                      const SizedBox(width: 12),
                      Expanded(
                        child: _summaryPill(
                          'Best Accuracy',
                          '${_bestAccuracy.toStringAsFixed(1)}%',
                          const Color(0xFF0D9488),
                          const Color(0xFFCCFBF1),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _history.isEmpty
                        ? Center(
                            child: Text(
                              'Abhi tak koi test complete nahi hua hai.',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 15,
                              ),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            itemCount: _history.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, index) {
                              final item = _history[index];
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.bold,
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
        backgroundColor: const Color(0xFFF3F6FC),
        appBar: AppBar(
          toolbarHeight: isCompact ? 44 : kToolbarHeight,
          foregroundColor: Colors.white,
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
                    letterSpacing: 0.5,
                  ),
                ),
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF4F46E5),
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
              tooltip: 'Typing History & Best WPM',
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
            _TypingGameTab(soundEnabled: _soundEnabled),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// TAB 1: COLORFUL TYPING SPEED TEST (RESPONSIVE)
// =========================================================
class _TypingSpeedTab extends StatefulWidget {
  final bool soundEnabled;
  final Function(TypingRecord) onComplete;

  const _TypingSpeedTab({required this.soundEnabled, required this.onComplete});

  @override
  State<_TypingSpeedTab> createState() => _TypingSpeedTabState();
}

class _TypingSpeedTabState extends State<_TypingSpeedTab> {
  final Map<String, List<String>> _bank = {
    'Easy': [
      "the sun rises in the east and sets in the west every single day with a bright golden light across the clear blue sky",
      "good habits take time to build but once you practice every morning your speed and focus grow faster than you expect",
      "learning to type without looking at the keyboard saves hours of effort and makes every computer task feel smooth and easy",
    ],
    'Medium': [
      "Consistency is the key to mastering any skill in life. Whether you are learning to code, preparing for competitive exams, or improving your typing speed, daily practice builds strong muscle memory.",
      "Patna is one of the oldest continuously inhabited cities in the world, located on the southern bank of the river Ganga. It has a rich history of education, culture, and administration.",
      "Good software is not just about writing code that works today; it is about writing clean, modular code that is easy to debug and improve tomorrow.",
    ],
    'Hard': [
      "In 2026, SSC CGL & RRB NTPC exams require 35 WPM (10,500 KDPH) with <5% error! Practice symbols like @, #, %, & numbers (0-9) daily.",
      "Server latency dropped by 42.8% after moving /api/v2/quiz?limit=100 to Node.js v22; CPU usage stayed under 18.5% during peak traffic!",
      "Order #8492-IN: Total = Rs. 1,499.50 (incl. 18% GST). Please verify email_id@domain.in & PIN: 800001 before 06:30 PM!",
    ],
  };

  String _difficulty = 'Medium';
  late String _targetText;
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
    final list = _bank[_difficulty]!;
    _targetText = list[Random().nextInt(list.length)];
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
      int idx = value.length - 1;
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

    int elapsedSeconds = _selectedDuration - _remainingSeconds;
    if (elapsedSeconds > 0) {
      double minutes = elapsedSeconds / 60.0;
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
    List<TextSpan> spans = [];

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
            letterSpacing: 0.4,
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

    final difficultyRow = Row(
      children: ['Easy', 'Medium', 'Hard'].map((level) {
        final selected = _difficulty == level;
        final Color activeColor = level == 'Easy'
            ? const Color(0xFF16A34A)
            : level == 'Medium'
            ? const Color(0xFF4F46E5)
            : const Color(0xFFDC2626);
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: ChoiceChip(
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
            visualDensity: isLandscape
                ? VisualDensity.compact
                : VisualDensity.standard,
            materialTapTargetSize: isLandscape
                ? MaterialTapTargetSize.shrinkWrap
                : MaterialTapTargetSize.padded,
            labelPadding: EdgeInsets.symmetric(horizontal: isLandscape ? 4 : 6),
            label: Text(
              '${sec}s',
              style: TextStyle(
                fontSize: isLandscape ? 11 : 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            selected: selected,
            selectedColor: const Color(0xFFEEF2FF),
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
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF4F46E5), width: 2),
        ),
      ),
    );

    // LANDSCAPE: Paragraph left side + Stats, Typing Box & Controls right side
    if (isLandscape) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 3,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFC7D2FE),
                    width: 1.5,
                  ),
                ),
                child: SingleChildScrollView(
                  child: RichText(
                    text: TextSpan(children: _buildHighlightedText()),
                  ),
                ),
              ),
            ),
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

    // PORTRAIT: Vertical colorful layout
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
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFC7D2FE), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4F46E5).withOpacity(0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: RichText(text: TextSpan(children: _buildHighlightedText())),
          ),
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
// TAB 2: SSC / RAILWAY OFFICIAL CBT EXAM MODE (RESPONSIVE)
// =========================================================
class _SscExamTab extends StatefulWidget {
  final bool soundEnabled;
  final Function(TypingRecord) onComplete;

  const _SscExamTab({required this.soundEnabled, required this.onComplete});

  @override
  State<_SscExamTab> createState() => _SscExamTabState();
}

class _SscExamTabState extends State<_SscExamTab> {
  final String _sscPassage =
      "The Constitution of India is the supreme law of the country. It lays down the framework defining fundamental political principles, establishes the structure, procedures, powers, and duties of government institutions, and sets out fundamental rights, directive principles, and the duties of citizens. It is the longest written constitution of any sovereign country in the world. Public administration plays a vital role in implementing government policies effectively across rural and urban regions. Transparency, accountability, and digital governance have significantly improved public service delivery in recent years. Citizens can now access essential services online with greater speed and accuracy than ever before.";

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

    if (value.length >= _sscPassage.length) {
      _submitExam();
    }
  }

  void _calculateExamStats(String typed) {
    int correct = 0;
    int wrong = 0;
    for (int i = 0; i < typed.length; i++) {
      if (i < _sscPassage.length && typed[i] == _sscPassage[i]) {
        correct++;
      } else {
        wrong++;
      }
    }
    _mistakes = wrong;
    _errorPercent = typed.isEmpty ? 0.0 : (wrong / typed.length) * 100;

    int elapsed = (_examMinutes * 60) - _remainingSeconds;
    if (elapsed > 0) {
      double mins = elapsed / 60.0;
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
        mode: 'SSC Exam (${_examMinutes}m)',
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

    final headerBar = Container(
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: isLandscape ? 6 : 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF1E3A8A),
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
                  'SSC DEST / CBT TYPING TEST',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: isLandscape ? 12 : 14,
                  ),
                ),
                Text(
                  'Target: 35 WPM • Error Limit: < 5%',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: isLandscape ? 10 : 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isLandscape ? 10 : 14,
              vertical: isLandscape ? 4 : 7,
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
                fontSize: isLandscape ? 15 : 18,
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
      padding: EdgeInsets.all(isLandscape ? 12 : 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1E3A8A), width: 1.5),
      ),
      child: SingleChildScrollView(
        child: Text(
          _sscPassage,
          style: TextStyle(
            fontSize: _fontSize,
            height: 1.6,
            color: const Color(0xFF111827),
            fontWeight: FontWeight.w500,
          ),
        ),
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
                  ? 'Backspace LOCKED hai...'
                  : 'Type passage here...')
            : 'Start SSC Exam dabao...',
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
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                label: Text('${m}m', style: const TextStyle(fontSize: 12)),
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
            const Text(
              'Lock BS',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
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
          SizedBox(height: 190, child: passageBox),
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
// TAB 3: COLORFUL WORD RUSH TYPING GAME (RESPONSIVE)
// =========================================================
class _TypingGameTab extends StatefulWidget {
  final bool soundEnabled;
  const _TypingGameTab({required this.soundEnabled});

  @override
  State<_TypingGameTab> createState() => _TypingGameTabState();
}

class _TypingGameTabState extends State<_TypingGameTab> {
  final List<String> _wordBank = [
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
  ];

  final TextEditingController _inputController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  String _currentWord = '';
  int _score = 0;
  int _highScore = 0;
  int _streak = 0;
  int _lives = 3;
  double _wordTimeLeft = 1.0;
  int _wordDurationMs = 4500;

  bool _isPlaying = false;
  bool _isGameOver = false;
  Timer? _gameTimer;

  @override
  void dispose() {
    _gameTimer?.cancel();
    _inputController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _startGame() {
    _gameTimer?.cancel();
    setState(() {
      _score = 0;
      _streak = 0;
      _lives = 3;
      _wordDurationMs = 4500;
      _isPlaying = true;
      _isGameOver = false;
      _inputController.clear();
      _pickNextWord();
    });
    _focusNode.requestFocus();
    _startWordTimer();
  }

  void _pickNextWord() {
    _currentWord = _wordBank[Random().nextInt(_wordBank.length)];
    _wordTimeLeft = 1.0;
  }

  void _startWordTimer() {
    _gameTimer?.cancel();
    const tickMs = 50;
    _gameTimer = Timer.periodic(const Duration(milliseconds: tickMs), (timer) {
      setState(() {
        _wordTimeLeft -= tickMs / _wordDurationMs;
        if (_wordTimeLeft <= 0) {
          if (widget.soundEnabled) HapticFeedback.heavyImpact();
          _lives--;
          _streak = 0;
          _inputController.clear();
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
    if (widget.soundEnabled) HapticFeedback.selectionClick();
    setState(() {});
    if (value.trim().toLowerCase() == _currentWord) {
      if (widget.soundEnabled) SystemSound.play(SystemSoundType.click);
      setState(() {
        _streak++;
        _score += 10 + (_streak * 2);
        if (_score > _highScore) _highScore = _score;
        _wordDurationMs = max(1800, 4500 - (_score * 8));
        _inputController.clear();
        _pickNextWord();
      });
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
    final typed = _inputController.text.toLowerCase();
    return List.generate(_currentWord.length, (i) {
      Color color = const Color(0xFF1E293B);
      if (i < typed.length) {
        color = typed[i] == _currentWord[i]
            ? const Color(0xFF15803D)
            : const Color(0xFFDC2626);
      }
      return TextSpan(
        text: _currentWord[i],
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          letterSpacing: 2.5,
          color: color,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLandscape = size.width > size.height;

    final topBar = Container(
      padding: EdgeInsets.symmetric(
        horizontal: 14,
        vertical: isLandscape ? 8 : 14,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7C3AED), Color(0xFF4F46E5)],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Score: $_score',
            style: TextStyle(
              fontSize: isLandscape ? 15 : 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            '🔥 $_streak',
            style: TextStyle(
              fontSize: isLandscape ? 14 : 17,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFFDE047),
            ),
          ),
          Text(
            'Best: $_highScore',
            style: TextStyle(
              fontSize: isLandscape ? 13 : 14,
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
                size: isLandscape ? 20 : 24,
              ),
            ),
          ),
        ],
      ),
    );

    final startButton = ElevatedButton.icon(
      onPressed: _startGame,
      icon: const Icon(Icons.play_arrow_rounded),
      label: Text(
        _isGameOver ? 'Play Again' : 'Start Game',
        style: TextStyle(fontSize: isLandscape ? 15 : 16),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF7C3AED),
        foregroundColor: Colors.white,
        padding: EdgeInsets.symmetric(
          horizontal: isLandscape ? 24 : 36,
          vertical: isLandscape ? 12 : 16,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );

    final progressBar = ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: LinearProgressIndicator(
        value: _wordTimeLeft.clamp(0.0, 1.0),
        minHeight: isLandscape ? 10 : 12,
        backgroundColor: Colors.grey.shade300,
        color: _wordTimeLeft < 0.3 ? Colors.red : const Color(0xFF0D9488),
      ),
    );

    final wordCard = Container(
      padding: EdgeInsets.symmetric(
        horizontal: isLandscape ? 20 : 32,
        vertical: isLandscape ? 16 : 22,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFC4B5FD), width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withOpacity(0.12),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: RichText(
          text: TextSpan(children: _buildGameWordSpans(isLandscape ? 32 : 42)),
        ),
      ),
    );

    final gameInput = TextField(
      controller: _inputController,
      focusNode: _focusNode,
      autocorrect: false,
      enableSuggestions: false,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: isLandscape ? 20 : 24,
        fontWeight: FontWeight.w600,
      ),
      onChanged: _onGameInput,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        hintText: 'Type fast...',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF7C3AED), width: 2),
        ),
      ),
    );

    if (isLandscape) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            topBar,
            const SizedBox(height: 16),
            if (!_isPlaying)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isGameOver
                          ? Icons.sentiment_dissatisfied_rounded
                          : Icons.rocket_launch_rounded,
                      size: 52,
                      color: const Color(0xFF7C3AED),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isGameOver
                                ? 'Game Over! Score: $_score'
                                : 'Word Rush Challenge',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Timer khatam hone se pehle word type karo. Speed badhti jayegi!',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    startButton,
                  ],
                ),
              )
            else ...[
              progressBar,
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: wordCard),
                  const SizedBox(width: 14),
                  Expanded(child: gameInput),
                ],
              ),
            ],
          ],
        ),
      );
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            topBar,
            const SizedBox(height: 32),
            if (!_isPlaying) ...[
              Icon(
                _isGameOver
                    ? Icons.sentiment_dissatisfied_rounded
                    : Icons.rocket_launch_rounded,
                size: 74,
                color: const Color(0xFF7C3AED),
              ),
              const SizedBox(height: 14),
              Text(
                _isGameOver
                    ? 'Game Over! Score: $_score'
                    : 'Word Rush Challenge',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Timer khatam hone se pehle word type karo.\nHar sahi word par speed badhti jayegi!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: Colors.black54),
              ),
              const SizedBox(height: 28),
              startButton,
            ] else ...[
              progressBar,
              const SizedBox(height: 32),
              wordCard,
              const SizedBox(height: 28),
              gameInput,
            ],
          ],
        ),
      ),
    );
  }
}
