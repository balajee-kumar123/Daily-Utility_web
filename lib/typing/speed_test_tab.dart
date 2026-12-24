import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'typing_data.dart';
import 'typing_models.dart';

class SpeedTestTab extends StatefulWidget {
  final bool soundEnabled;
  final ValueChanged<TypingRecord> onComplete;

  const SpeedTestTab({
    super.key,
    required this.soundEnabled,
    required this.onComplete,
  });

  @override
  State<SpeedTestTab> createState() => _SpeedTestTabState();
}

class _SpeedTestTabState extends State<SpeedTestTab> {
  final Random _random = Random();
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  String _difficulty = 'Medium';
  String _targetText = '';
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

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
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

  void _startTimer() {
    _isRunning = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_remainingSeconds <= 1) {
        _finishTest(timeUp: true);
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

    setState(() => _calculateStats(value));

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
      _wpm = ((correctChars / 5) / (elapsedSeconds / 60.0)).round();
    } else {
      _wpm = 0;
    }
  }

  void _finishTest({bool timeUp = false}) {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isFinished = true;
      if (timeUp) _remainingSeconds = 0;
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
    return List.generate(_targetText.length, (i) {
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

      return TextSpan(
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
      );
    });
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
          border: Border.all(color: color.withAlpha(64)),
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
                        _remainingSeconds = _selectedDuration;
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
        border: Border.all(color: diffColor.withAlpha(72), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: diffColor.withAlpha(18),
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
                        color: diffColor.withAlpha(30),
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
          LinearProgressIndicator(
            value: progress,
            minHeight: 4,
            backgroundColor: Colors.grey.shade200,
            color: diffColor,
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
                    'Speed: $_wpm WPM • Accuracy: ${_accuracy.toStringAsFixed(1)}% • Mistakes: $_mistakes',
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
}
