import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'quiz_api_service.dart';

class QuizExamScreen extends StatefulWidget {
  final String studentName;
  final String subject;
  final String topic;
  final List questions;
  final bool initialHindi;
  final bool isPracticeMode;

  const QuizExamScreen({
    super.key,
    required this.studentName,
    required this.subject,
    required this.topic,
    required this.questions,
    required this.initialHindi,
    this.isPracticeMode = false,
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
  int _timeTakenSeconds = 0;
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
    _totalSeconds = widget.questions.length * 45;
    _remainingSeconds = _totalSeconds;
    if (!widget.isPracticeMode) {
      _startTimer();
    }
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
    final timeTaken =
        widget.isPracticeMode ? 0 : (_totalSeconds - _remainingSeconds);

    setState(() {
      _correct = c;
      _wrong = w;
      _unattempted = u;
      _score = finalScore;
      _timeTakenSeconds = timeTaken;
      _isSubmitted = true;
    });

    if (!widget.isPracticeMode) {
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
  }

  void _retryWrongQuestions() {
    final List wrongQuestions = [];
    for (int i = 0; i < widget.questions.length; i++) {
      final correctIdx = widget.questions[i]['correctIndex'];
      if (_selectedAnswers.containsKey(i) &&
          _selectedAnswers[i] != correctIdx) {
        wrongQuestions.add(widget.questions[i]);
      }
    }
    if (wrongQuestions.isEmpty) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => QuizExamScreen(
          studentName: widget.studentName,
          subject: widget.subject,
          topic: '${widget.topic} (Retry)',
          questions: wrongQuestions,
          initialHindi: _isHindi,
          isPracticeMode: true,
        ),
      ),
    );
  }

  Future<void> _copyChallenge() async {
    final maxScore = widget.questions.length * 2;
    final int attempted = _correct + _wrong;
    final double accuracy =
        attempted > 0 ? (_correct / attempted) * 100.0 : 0.0;

    // Pick 1 tricky/wrong question to challenge friend (fallback to first question)
    dynamic challengeQ = widget.questions.first;
    for (int i = 0; i < widget.questions.length; i++) {
      final correctIdx = widget.questions[i]['correctIndex'];
      if (_selectedAnswers.containsKey(i) &&
          _selectedAnswers[i] != correctIdx) {
        challengeQ = widget.questions[i];
        break;
      }
    }

    final langData = _isHindi ? challengeQ['hi'] : challengeQ['en'];
    final options = langData['options'] as List;

    final cleanTopic = widget.topic.replaceAll(' (Retry)', '').trim();
    final encodedTopic = Uri.encodeComponent(cleanTopic);
    final encodedName = Uri.encodeComponent(widget.studentName);
    final challengeUrl =
        'https://daily-utility-web.onrender.com/?quiz=1&topic=$encodedTopic&by=$encodedName';

    final String shareText = '''
🏆 *SSC CBT Quiz Challenge!*
👤 ${widget.studentName} ne *${widget.subject} ($cleanTopic)* mein score kiya:
📊 Score: *${_score.toStringAsFixed(2)} / $maxScore* | 🎯 Accuracy: *${accuracy.toStringAsFixed(1)}%*

🔥 *Aapke liye 1 Sawal:*
Q: ${langData['question']}
A) ${options[0]}
B) ${options[1]}
C) ${options[2]}
D) ${options[3]}

Kya tum is sawal ka sahi jawab de sakte ho ya mere se better score kar sakte ho? 👇
$challengeUrl
''';

    await Clipboard.setData(ClipboardData(text: shareText.trim()));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Challenge copied! WhatsApp ya Telegram par paste karo.'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
    }
  }

  void _openPalette() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Question Palette',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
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
                        border: idx == _currentIndex
                            ? Border.all(
                                color: const Color(0xFF0F172A),
                                width: 2,
                              )
                            : null,
                      ),
                      child: Text(
                        '${idx + 1}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: fg,
                        ),
                      ),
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
    final String appBarTitle = _isSubmitted
        ? (widget.isPracticeMode ? 'Practice Summary' : 'Exam Result')
        : (widget.isPracticeMode
            ? 'Practice Mode'
            : '⏱ ${_formatTime(_remainingSeconds)}');

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: Text(
          appBarTitle,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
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
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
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
    final int correctIdx = q['correctIndex'] as int;
    final int? selected = _selectedAnswers[_currentIndex];
    final bool isAnswered = selected != null;
    final bool isMarked = _markedForReview.contains(_currentIndex);
    final String explanation = (langData['explanation'] ?? '').toString();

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
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF475569),
                      ),
                    ),
                    Text(
                      'Answered: ${_selectedAnswers.length}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF16A34A),
                      ),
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
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      height: 1.45,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ...List.generate(options.length, (i) {
                  final isSelected = selected == i;

                  Color bgColor = Colors.white;
                  Color borderColor = const Color(0xFFE2E8F0);
                  Color avatarBg = const Color(0xFFE2E8F0);
                  Color avatarFg = const Color(0xFF0F172A);
                  double borderWidth = 1;

                  if (widget.isPracticeMode && isAnswered) {
                    if (i == correctIdx) {
                      bgColor = const Color(0xFFDCFCE7);
                      borderColor = const Color(0xFF16A34A);
                      avatarBg = const Color(0xFF16A34A);
                      avatarFg = Colors.white;
                      borderWidth = 2;
                    } else if (isSelected) {
                      bgColor = const Color(0xFFFEE2E2);
                      borderColor = const Color(0xFFDC2626);
                      avatarBg = const Color(0xFFDC2626);
                      avatarFg = Colors.white;
                      borderWidth = 2;
                    }
                  } else if (isSelected) {
                    bgColor = const Color(0xFFEEF2FF);
                    borderColor = const Color(0xFF4F46E5);
                    avatarBg = const Color(0xFF4F46E5);
                    avatarFg = Colors.white;
                    borderWidth = 2;
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        if (widget.isPracticeMode && isAnswered) return;
                        setState(() => _selectedAnswers[_currentIndex] = i);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: borderColor,
                            width: borderWidth,
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 13,
                              backgroundColor: avatarBg,
                              child: Text(
                                String.fromCharCode(65 + i),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: avatarFg,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                options[i].toString(),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                // Instant Explanation Box (Practice Mode Only)
                if (widget.isPracticeMode &&
                    isAnswered &&
                    explanation.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6, bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEFCE8),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFDE047)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isHindi
                              ? '💡 व्याख्या (Explanation):'
                              : '💡 Explanation:',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF854D0E),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          explanation,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: Color(0xFF422006),
                          ),
                        ),
                      ],
                    ),
                  ),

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
                      icon: Icon(
                        Icons.bookmark_rounded,
                        color: isMarked
                            ? const Color(0xFF9333EA)
                            : const Color(0xFF64748B),
                      ),
                      label: Text(
                        isMarked ? 'Marked' : 'Mark for Review',
                        style: TextStyle(
                          color: isMarked
                              ? const Color(0xFF9333EA)
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (!widget.isPracticeMode && selected != null)
                      TextButton(
                        onPressed: () => setState(
                          () => _selectedAnswers.remove(_currentIndex),
                        ),
                        child: const Text(
                          'Clear Response',
                          style: TextStyle(color: Color(0xFFDC2626)),
                        ),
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
                  onPressed: _currentIndex > 0
                      ? () => setState(() => _currentIndex--)
                      : null,
                  child: const Text('← Previous'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _currentIndex < widget.questions.length - 1
                    ? ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4F46E5),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => setState(() => _currentIndex++),
                        child: Text(
                          widget.isPracticeMode ? 'Next →' : 'Save & Next →',
                        ),
                      )
                    : ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _submitExam,
                        child: Text(
                          widget.isPracticeMode
                              ? 'Finish Practice'
                              : 'Submit Exam',
                        ),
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
    final int attempted = _correct + _wrong;
    final double accuracy =
        attempted > 0 ? (_correct / attempted) * 100.0 : 0.0;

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
              Text(
                widget.studentName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${_score.toStringAsFixed(2)} / $maxScore',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF4F46E5),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _statBadge('Correct', '$_correct', const Color(0xFF16A34A)),
                  _statBadge('Wrong', '$_wrong', const Color(0xFFDC2626)),
                  _statBadge(
                    'Skipped',
                    '$_unattempted',
                    const Color(0xFF64748B),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Divider(color: Color(0xFFE2E8F0)),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _statBadge(
                    'Accuracy',
                    '${accuracy.toStringAsFixed(1)}%',
                    const Color(0xFF0284C7),
                  ),
                  if (!widget.isPracticeMode)
                    _statBadge(
                      'Time Taken',
                      _formatTime(_timeTakenSeconds),
                      const Color(0xFF7C3AED),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F46E5),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _copyChallenge,
                  icon: const Icon(Icons.share_rounded),
                  label: const Text(
                    'Challenge Friends (Copy Score + Q)',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              if (_wrong > 0) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _retryWrongQuestions,
                    icon: const Icon(Icons.replay_rounded),
                    label: Text(
                      'Retry $_wrong Wrong ${_wrong == 1 ? 'Question' : 'Questions'} (Practice Mode)',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Detailed Solutions (Tap EN/HI above to switch language)',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: Color(0xFF334155),
          ),
        ),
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
              border: Border.all(
                color: userIdx == null
                    ? const Color(0xFFCBD5E1)
                    : (isRight
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFDC2626)),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Q${i + 1}. ${langData['question']}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Correct Answer: ${options[correctIdx]}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF16A34A),
                  ),
                ),
                if (userIdx != null && !isRight)
                  Text(
                    'Your Answer: ${options[userIdx]}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                if ((langData['explanation'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    '💡 ${langData['explanation']}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF475569),
                    ),
                  ),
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
        Text(
          val,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}