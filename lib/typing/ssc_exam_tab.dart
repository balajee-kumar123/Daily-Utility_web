import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'typing_data.dart';
import 'typing_models.dart';

class SscExamTab extends StatefulWidget {
  final bool soundEnabled;
  final ValueChanged<TypingRecord> onComplete;

  const SscExamTab({
    super.key,
    required this.soundEnabled,
    required this.onComplete,
  });

  @override
  State<SscExamTab> createState() => _SscExamTabState();
}

class _SscExamTabState extends State<SscExamTab> {
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _customCtrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  int _passageIndex = 0;
  SscPassage? _customPassage;
  SscPassage get _currentPassage =>
      _customPassage ?? TypingData.sscPassages[_passageIndex];

  int _examMinutes = 10;
  int _remainingSeconds = 600;
  bool _backspaceLocked = false;
  bool _isRunning = false;
  bool _isFinished = false;
  double _fontSize = 19.0;
  String _lastText = '';
  Timer? _timer;

  int _keystrokes = 0;
  int _kdph = 0;
  int _charMistakes = 0;
  int _fullMistakes = 0;
  int _halfMistakes = 0;
  int _netWpm = 0;
  double _errorPercent = 0.0;

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _customCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String _formatTime(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _resetStatsOnly() {
    _controller.clear();
    _lastText = '';
    _isFinished = false;
    _keystrokes = 0;
    _kdph = 0;
    _charMistakes = 0;
    _fullMistakes = 0;
    _halfMistakes = 0;
    _netWpm = 0;
    _errorPercent = 0.0;
    _remainingSeconds = _examMinutes * 60;
  }

  void _nextPassage() {
    if (_isRunning) return;
    setState(() {
      if (_customPassage != null) {
        _customPassage = null;
      } else {
        _passageIndex = (_passageIndex + 1) % TypingData.sscPassages.length;
      }
      _resetStatsOnly();
    });
  }

  Future<void> _openCustomPassageDialog() async {
    if (_isRunning) return;
    _customCtrl.text = _customPassage?.text ?? '';
    final pasted = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Custom SSC Passage'),
          content: TextField(
            controller: _customCtrl,
            minLines: 4,
            maxLines: 8,
            decoration: const InputDecoration(
              hintText: 'Apna passage yahan paste karo (min 20 characters)...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, _customCtrl.text.trim()),
              child: const Text('Use Passage'),
            ),
          ],
        );
      },
    );

    if (!mounted || pasted == null || pasted.length < 20) return;
    setState(() {
      _customPassage = SscPassage(title: 'Custom Passage', text: pasted);
      _resetStatsOnly();
    });
  }

  void _startExam() {
    _timer?.cancel();
    setState(() {
      _resetStatsOnly();
      _isRunning = true;
    });
    _focusNode.requestFocus();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_remainingSeconds <= 1) {
        _submitExam(timeUp: true);
      } else {
        setState(() {
          _remainingSeconds--;
          _calculateLiveStats(_controller.text);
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
      _keystrokes += value.length - _lastText.length;
      if (widget.soundEnabled) {
        HapticFeedback.selectionClick();
        SystemSound.play(SystemSoundType.click);
      }
    }

    _lastText = value;
    setState(() => _calculateLiveStats(value));

    if (value.length >= _currentPassage.text.length) {
      _submitExam();
    }
  }

  void _calculateLiveStats(String typed) {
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
    _charMistakes = wrong;
    _errorPercent = typed.isEmpty ? 0.0 : (wrong / typed.length) * 100;

    final elapsed = (_examMinutes * 60) - _remainingSeconds;
    if (elapsed > 0) {
      _netWpm = max(0, (((correct - wrong) / 5) / (elapsed / 60.0)).round());
      _kdph = ((_keystrokes / elapsed) * 3600).round();
    } else {
      _netWpm = 0;
      _kdph = 0;
    }
  }

  String _cleanWord(String word) => word
      .replaceAll(RegExp(r'^[^a-zA-Z0-9]+|[^a-zA-Z0-9]+$'), '')
      .toLowerCase();

  void _calculateWordMistakes(String target, String typed) {
    final targetWords = target
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final typedWords = typed
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    if (typedWords.isEmpty) {
      _fullMistakes = 0;
      _halfMistakes = 0;
      _errorPercent = 0.0;
      return;
    }

    int i = 0;
    int j = 0;
    int full = 0;
    int half = 0;

    while (i < targetWords.length && j < typedWords.length) {
      final tRaw = targetWords[i];
      final yRaw = typedWords[j];

      if (tRaw == yRaw) {
        i++;
        j++;
        continue;
      }

      final tClean = _cleanWord(tRaw);
      final yClean = _cleanWord(yRaw);
      if (tClean.isNotEmpty && tClean == yClean) {
        half++;
        i++;
        j++;
        continue;
      }

      // Chhota lookahead taaki 1 word skip/extra hone par poora text shift na ho
      bool matchedSkip = false;
      for (int step = 1; step <= 3 && i + step < targetWords.length; step++) {
        if (yClean.isNotEmpty && _cleanWord(targetWords[i + step]) == yClean) {
          full += step;
          i += step;
          matchedSkip = true;
          break;
        }
      }
      if (matchedSkip) continue;

      bool matchedExtra = false;
      for (int step = 1; step <= 3 && j + step < typedWords.length; step++) {
        if (tClean.isNotEmpty && _cleanWord(typedWords[j + step]) == tClean) {
          full += step;
          j += step;
          matchedExtra = true;
          break;
        }
      }
      if (matchedExtra) continue;

      full++;
      i++;
      j++;
    }

    if (j < typedWords.length) {
      full += typedWords.length - j;
    }

    _fullMistakes = full;
    _halfMistakes = half;
    final attempted = max(1, i);
    _errorPercent = ((full + (half * 0.5)) / attempted) * 100;
  }

  void _submitExam({bool timeUp = false}) {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isFinished = true;
      if (timeUp) _remainingSeconds = 0;
      _calculateLiveStats(_controller.text);
      _calculateWordMistakes(_currentPassage.text, _controller.text);
    });

    final now = TimeOfDay.now();
    final label = _customPassage != null ? 'Custom' : 'P${_passageIndex + 1}';
    widget.onComplete(
      TypingRecord(
        mode: 'SSC Exam (${_examMinutes}m • $label)',
        wpm: _netWpm,
        accuracy: max(0, 100 - _errorPercent),
        mistakes: _fullMistakes + _halfMistakes,
        timeLabel:
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      ),
    );
  }

  Widget _examStat(String label, String value, Color color, bool compact) {
    return Expanded(
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: compact ? 2 : 3),
        padding: EdgeInsets.symmetric(vertical: compact ? 5 : 9, horizontal: 2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(compact ? 8 : 12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: compact ? 12 : 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: compact ? 9 : 10,
                color: Colors.grey.shade600,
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
    final progress = _currentPassage.text.isEmpty
        ? 0.0
        : (_controller.text.length / _currentPassage.text.length).clamp(
            0.0,
            1.0,
          );
    final passedBenchmark = _errorPercent <= 5 && _netWpm >= 30;

    final headerBar = Container(
      padding: EdgeInsets.symmetric(
        horizontal: 10,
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
                  _customPassage != null
                      ? 'SSC DEST / CBT • Custom'
                      : 'SSC DEST / CBT • Passage ${_passageIndex + 1}/${TypingData.sscPassages.length}',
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
          if (!_isRunning) ...[
            IconButton(
              tooltip: 'Paste Custom Passage',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: _openCustomPassageDialog,
              icon: const Icon(Icons.edit_note_rounded, color: Colors.white),
            ),
            IconButton(
              tooltip: 'Next SSC Passage',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: _nextPassage,
              icon: const Icon(Icons.skip_next_rounded, color: Colors.white),
            ),
          ],
          const SizedBox(width: 4),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isLandscape ? 9 : 11,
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
                fontSize: isLandscape ? 13 : 16,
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
        _examStat('KDPH', '$_kdph', const Color(0xFF7C3AED), isLandscape),
        _examStat('Net WPM', '$_netWpm', const Color(0xFF0D9488), isLandscape),
        _examStat(
          'Err %',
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
              onPressed: () => _submitExam(),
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
                activeTrackColor: const Color(0xFFFCA5A5),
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
      padding: EdgeInsets.all(isLandscape ? 8 : 12),
      decoration: BoxDecoration(
        color: passedBenchmark
            ? const Color(0xFFDCFCE7)
            : const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: passedBenchmark ? Colors.green : Colors.red),
      ),
      child: Column(
        children: [
          Text(
            passedBenchmark
                ? 'BENCHMARK PASSED (30+ WPM, ≤5% Err)'
                : 'NEEDS PRACTICE (Target: 30+ WPM, ≤5% Err)',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: isLandscape ? 11 : 13,
              fontWeight: FontWeight.bold,
              color: passedBenchmark
                  ? const Color(0xFF15803D)
                  : const Color(0xFFB91C1C),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Full: $_fullMistakes • Half: $_halfMistakes • Char Err: $_charMistakes • KDPH: $_kdph • Err: ${_errorPercent.toStringAsFixed(1)}%',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: isLandscape ? 10 : 12,
              color: Colors.black87,
            ),
          ),
        ],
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
}
