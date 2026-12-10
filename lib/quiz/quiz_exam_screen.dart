import 'dart:async';
import 'package:flutter/material.dart';
import 'quiz_api_service.dart';

class QuizExamScreen extends StatefulWidget {
  final String studentName;
  final String subject;
  final String topic;
  final List questions;
  final bool initialHindi;

  const QuizExamScreen({
    super.key,
    required this.studentName,
    required this.subject,
    required this.topic,
    required this.questions,
    required this.initialHindi,
  });

  @override
  State<QuizExamScreen> createState() => _QuizExamScreenState();
}

class _QuizExamScreenState extends State<QuizExamScreen> {
  late bool _isHindi;
  int _currentIndex = 0;
  final Map<int, int> _selectedAnswers = {};
  final Set<int> _markedForReview = {};

  late int _totalSeconds;
  late int _remainingSeconds;
  Timer? _timer;
  bool _isSubmitted = false;

  int _correct = 0;
  int _wrong = 0;
  int _unattempted = 0;
  double _score = 0.0;

  @override
  void initState() {
    super.initState();
    _isHindi = widget.initialHindi;
    // SSC Pace: 45 seconds per question
    _totalSeconds = widget.questions.length * 45;
    _remainingSeconds = _totalSeconds;
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remainingSeconds <= 1) {
        t.cancel();
        _submitExam();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatTime(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _submitExam() async {
    if (_isSubmitted) return;
    _timer?.cancel();

    int c = 0, w = 0, u = 0;
    for (int i = 0; i < widget.questions.length; i++) {
      final correctIdx = widget.questions[i]['correctIndex'];
      if (!_selectedAnswers.containsKey(i)) {
        u++;
      } else if (_selectedAnswers[i] == correctIdx) {
        c++;
      } else {
        w++;
      }
    }

    final finalScore = (c * 2.0) - (w * 0.5);
    final timeTaken = _totalSeconds - _remainingSeconds;

    setState(() {
      _correct = c;
      _wrong = w;
      _unattempted = u;
      _score = finalScore;
      _isSubmitted = true;
    });

    // Save Student Name + Score to MongoDB silently
    try {
      await QuizApiService.submitResult(
        studentName: widget.studentName,
        subject: widget.subject,
        topic: widget.topic,
        totalQuestions: widget.questions.length,
        correct: c,
        wrong: w,
        unattempted: u,
        score: finalScore,
        timeTakenSeconds: timeTaken,
      );
    } catch (_) {}
  }

  void _openPalette() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Question Palette', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: widget.questions.length,
                itemBuilder: (_, idx) {
                  Color bg = const Color(0xFFE2E8F0);
                  Color fg = const Color(0xFF0F172A);
                  if (_markedForReview.contains(idx)) {
                    bg = const Color(0xFF9333EA);
                    fg = Colors.white;
                  } else if (_selectedAnswers.containsKey(idx)) {
                    bg = const Color(0xFF16A34A);
                    fg = Colors.white;
                  }
                  return InkWell(
                    onTap: () {
                      setState(() => _currentIndex = idx);
                      Navigator.pop(context);
                    },
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(10),
                        border: idx == _currentIndex ? Border.all(color: const Color(0xFF0F172A), width: 2) : null,
                      ),
                      child: Text('${idx + 1}', style: TextStyle(fontWeight: FontWeight.w800, color: fg)),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: Text(
          _isSubmitted ? 'Exam Result' : '⏱ ${_formatTime(_remainingSeconds)}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          // LIVE EN / HI LANGUAGE SWITCH
          TextButton(
            onPressed: () => setState(() => _isHindi = !_isHindi),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF4F46E5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _isHindi ? 'हिं → EN' : 'EN → हिं',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
              ),
            ),
          ),
          if (!_isSubmitted)
            IconButton(
              tooltip: 'Question Palette',
              icon: const Icon(Icons.grid_view_rounded),
              onPressed: _openPalette,
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: _isSubmitted ? _buildResultView() : _buildExamView(),
        ),
      ),
    );
  }

  Widget _buildExamView() {
    final q = widget.questions[_currentIndex];
    final langData = _isHindi ? q['hi'] : q['en'];
    final List<dynamic> options = langData['options'];
    final int? selected = _selectedAnswers[_currentIndex];
    final bool isMarked = _markedForReview.contains(_currentIndex);

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Question ${_currentIndex + 1} / ${widget.questions.length}',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF475569)),
                    ),
                    Text(
                      'Answered: ${_selectedAnswers.length}',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF16A34A)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Text(
                    langData['question'] ?? '',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, height: 1.45, color: Color(0xFF0F172A)),
                  ),
                ),
                const SizedBox(height: 16),
                ...List.generate(options.length, (i) {
                  final isSelected = selected == i;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => _selectedAnswers[_currentIndex] = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFFEEF2FF) : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected ? const Color(0xFF4F46E5) : const Color(0xFFE2E8F0),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 13,
                              backgroundColor: isSelected ? const Color(0xFF4F46E5) : const Color(0xFFE2E8F0),
                              child: Text(
                                String.fromCharCode(65 + i),
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: isSelected ? Colors.white : const Color(0xFF0F172A)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                options[i].toString(),
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          if (isMarked) {
                            _markedForReview.remove(_currentIndex);
                          } else {
                            _markedForReview.add(_currentIndex);
                          }
                        });
                      },
                      icon: Icon(Icons.bookmark_rounded, color: isMarked ? const Color(0xFF9333EA) : const Color(0xFF64748B)),
                      label: Text(isMarked ? 'Marked' : 'Mark for Review', style: TextStyle(color: isMarked ? const Color(0xFF9333EA) : const Color(0xFF64748B))),
                    ),
                    const Spacer(),
                    if (selected != null)
                      TextButton(
                        onPressed: () => setState(() => _selectedAnswers.remove(_currentIndex)),
                        child: const Text('Clear Response', style: TextStyle(color: Color(0xFFDC2626))),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        // Bottom Navigation Bar
        Container(
          padding: const EdgeInsets.all(14),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _currentIndex > 0 ? () => setState(() => _currentIndex--) : null,
                  child: const Text('← Previous'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _currentIndex < widget.questions.length - 1
                    ? ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4F46E5), foregroundColor: Colors.white),
                        onPressed: () => setState(() => _currentIndex++),
                        child: const Text('Save & Next →'),
                      )
                    : ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A), foregroundColor: Colors.white),
                        onPressed: _submitExam,
                        child: const Text('Submit Exam'),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResultView() {
    final maxScore = widget.questions.length * 2;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              Text(widget.studentName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF475569))),
              const SizedBox(height: 6),
              Text(
                '${_score.toStringAsFixed(2)} / $maxScore',
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFF4F46E5)),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _statBadge('Correct', '$_correct', const Color(0xFF16A34A)),
                  _statBadge('Wrong', '$_wrong', const Color(0xFFDC2626)),
                  _statBadge('Skipped', '$_unattempted', const Color(0xFF64748B)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text('Detailed Solutions (Tap EN/HI above to switch language)', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF334155))),
        const SizedBox(height: 10),
        ...List.generate(widget.questions.length, (i) {
          final q = widget.questions[i];
          final langData = _isHindi ? q['hi'] : q['en'];
          final options = langData['options'] as List;
          final correctIdx = q['correctIndex'] as int;
          final userIdx = _selectedAnswers[i];
          final isRight = userIdx == correctIdx;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: userIdx == null ? const Color(0xFFCBD5E1) : (isRight ? const Color(0xFF16A34A) : const Color(0xFFDC2626))),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Q${i + 1}. ${langData['question']}', style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                const SizedBox(height: 6),
                Text('Correct Answer: ${options[correctIdx]}', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF16A34A))),
                if (userIdx != null && !isRight)
                  Text('Your Answer: ${options[userIdx]}', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFDC2626))),
                if ((langData['explanation'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text('💡 ${langData['explanation']}', style: const TextStyle(fontSize: 13, color: Color(0xFF475569))),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _statBadge(String label, String val, Color color) {
    return Column(
      children: [
        Text(val, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B))),
      ],
    );
  }
}