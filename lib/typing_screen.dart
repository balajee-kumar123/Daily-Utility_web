import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

class TypingScreen extends StatelessWidget {
  const TypingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Typing Hub'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.speed), text: 'Speed Test'),
              Tab(icon: Icon(Icons.sports_esports), text: 'Word Rush Game'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _TypingSpeedTab(),
            _TypingGameTab(),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// TAB 1: TYPING SPEED CHECKER
// =========================================================
class _TypingSpeedTab extends StatefulWidget {
  const _TypingSpeedTab();

  @override
  State<_TypingSpeedTab> createState() => _TypingSpeedTabState();
}

class _TypingSpeedTabState extends State<_TypingSpeedTab> {
  final List<String> _paragraphs = [
    "Consistency is the key to mastering any skill in life. Whether you are learning to code, preparing for competitive exams, or improving your typing speed, daily practice builds strong muscle memory and sharpens your focus.",
    "Technology has transformed the way students learn and prepare for their careers. With the right tools, discipline, and curiosity, anyone can build useful applications and solve real world problems from a simple laptop.",
    "Patna is one of the oldest continuously inhabited cities in the world, located on the southern bank of the river Ganga. It has a rich history of education, culture, and administration spanning thousands of years.",
    "Good software is not just about writing code that works today, it is about writing clean and modular code that is easy to debug and improve tomorrow. Always test your edge cases before shipping.",
  ];

  late String _targetText;
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  int _selectedDuration = 60;
  int _remainingSeconds = 60;
  Timer? _timer;
  bool _isRunning = false;
  bool _isFinished = false;

  int _wpm = 0;
  double _accuracy = 100.0;
  int _mistakes = 0;

  @override
  void initState() {
    super.initState();
    _targetText = _paragraphs[Random().nextInt(_paragraphs.length)];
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
  }

  void _resetTest({bool changeParagraph = false}) {
    _timer?.cancel();
    setState(() {
      if (changeParagraph) {
        String nextText;
        do {
          nextText = _paragraphs[Random().nextInt(_paragraphs.length)];
        } while (nextText == _targetText && _paragraphs.length > 1);
        _targetText = nextText;
      }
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
      Color color = Colors.grey.shade600;
      Color? bgColor;

      if (i < typed.length) {
        if (typed[i] == _targetText[i]) {
          color = Colors.green.shade700;
        } else {
          color = Colors.red.shade700;
          bgColor = Colors.red.shade100;
        }
      } else if (i == typed.length && !_isFinished) {
        bgColor = Colors.indigo.shade100;
        color = Colors.black;
      }

      spans.add(
        TextSpan(
          text: _targetText[i],
          style: TextStyle(
            fontSize: 18,
            height: 1.6,
            color: color,
            backgroundColor: bgColor,
            fontWeight: i < typed.length ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      );
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Timer selector
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [30, 60, 120].map((sec) {
              final selected = _selectedDuration == sec;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: ChoiceChip(
                  label: Text('${sec}s'),
                  selected: selected,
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
          ),
          const SizedBox(height: 16),

          // Live Stats Row
          Row(
            children: [
              _statCard('Time', '${_remainingSeconds}s', Colors.indigo),
              _statCard('WPM', '$_wpm', Colors.teal),
              _statCard('Accuracy', '${_accuracy.toStringAsFixed(0)}%', Colors.orange),
              _statCard('Mistakes', '$_mistakes', Colors.red),
            ],
          ),
          const SizedBox(height: 16),

          // Target Paragraph Box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: RichText(
              text: TextSpan(children: _buildHighlightedText()),
            ),
          ),
          const SizedBox(height: 16),

          // Input Box
          TextField(
            controller: _controller,
            focusNode: _focusNode,
            enabled: !_isFinished,
            maxLines: 3,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: _onTextChanged,
            decoration: InputDecoration(
              hintText: 'Start typing here... timer will start automatically',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),

          if (_isFinished)
            Card(
              color: Colors.indigo.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'Test Complete!',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Speed: $_wpm WPM  |  Accuracy: ${_accuracy.toStringAsFixed(1)}%  |  Mistakes: $_mistakes',
                      style: const TextStyle(fontSize: 15),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _resetTest(changeParagraph: false),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Restart'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _resetTest(changeParagraph: true),
                  icon: const Icon(Icons.shuffle),
                  label: const Text('New Text'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Expanded(
      child: Card(
        elevation: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Column(
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }
}

// =========================================================
// TAB 2: WORD RUSH TYPING GAME
// =========================================================
class _TypingGameTab extends StatefulWidget {
  const _TypingGameTab();

  @override
  State<_TypingGameTab> createState() => _TypingGameTabState();
}

class _TypingGameTabState extends State<_TypingGameTab> {
  final List<String> _wordBank = [
    'flutter', 'python', 'server', 'coding', 'mobile', 'screen', 'button',
    'router', 'memory', 'stream', 'widget', 'future', 'object', 'string',
    'binary', 'syntax', 'kernel', 'branch', 'commit', 'deploy', 'render',
    'socket', 'buffer', 'cookie', 'layout', 'design', 'search', 'filter',
    'matrix', 'vector', 'thread', 'docker', 'laptop', 'signal', 'cursor',
  ];

  final TextEditingController _inputController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  String _currentWord = '';
  int _score = 0;
  int _highScore = 0;
  int _streak = 0;
  int _lives = 3;
  double _wordTimeLeft = 1.0; // 1.0 to 0.0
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
    if (value.trim().toLowerCase() == _currentWord) {
      setState(() {
        _streak++;
        _score += 10 + (_streak * 2);
        if (_score > _highScore) _highScore = _score;
        // Speed badhti jayegi jaise score badhega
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

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Top Bar: Score, Streak, Lives
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Score: $_score', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text('Streak: 🔥$_streak', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              Row(
                children: List.generate(
                  3,
                  (i) => Icon(
                    i < _lives ? Icons.favorite : Icons.favorite_border,
                    color: Colors.red,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Best Score: $_highScore', style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 32),

          if (!_isPlaying) ...[
            Icon(
              _isGameOver ? Icons.sentiment_dissatisfied : Icons.keyboard_alt_outlined,
              size: 64,
              color: Colors.indigo,
            ),
            const SizedBox(height: 12),
            Text(
              _isGameOver ? 'Game Over! Final Score: $_score' : 'Word Rush Challenge',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Timer khatam hone se pehle word type karo.\nHar sahi word par speed badhti jayegi!',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _startGame,
              icon: const Icon(Icons.play_arrow),
              label: Text(_isGameOver ? 'Play Again' : 'Start Game'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              ),
            ),
          ] else ...[
            // Progress Bar
            LinearProgressIndicator(
              value: _wordTimeLeft.clamp(0.0, 1.0),
              minHeight: 10,
              borderRadius: BorderRadius.circular(8),
              color: _wordTimeLeft < 0.3 ? Colors.red : Colors.indigo,
            ),
            const SizedBox(height: 32),

            // Current Word Display
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
              decoration: BoxDecoration(
                color: Colors.indigo.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.indigo.shade200),
              ),
              child: Text(
                _currentWord,
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
            ),
            const SizedBox(height: 28),

            // Typing Input
            TextField(
              controller: _inputController,
              focusNode: _focusNode,
              autocorrect: false,
              enableSuggestions: false,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22),
              onChanged: _onGameInput,
              decoration: InputDecoration(
                hintText: 'Type the word fast...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}