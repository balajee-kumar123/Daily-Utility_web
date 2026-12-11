import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quiz_api_service.dart';
import 'quiz_exam_screen.dart';
import 'quiz_admin_screen.dart';

class QuizLobbyScreen extends StatefulWidget {
  final String? initialTopic;
  final String? challengedBy;

  const QuizLobbyScreen({super.key, this.initialTopic, this.challengedBy});

  @override
  State<QuizLobbyScreen> createState() => _QuizLobbyScreenState();
}

class _QuizLobbyScreenState extends State<QuizLobbyScreen> {
  final TextEditingController _nameController = TextEditingController();
  List _topics = [];
  String _selectedSubjectFilter = 'All';
  String _selectedTopic = 'All';
  String _selectedSubject = 'All';
  int _selectedLimit = 20;
  bool _isHindiDefault = false;
  bool _loadingTopics = true;
  bool _startingExam = false;
  bool _isPracticeMode = false;

  @override
  void initState() {
    super.initState();
    _loadSavedName();
    _loadTopics();
  }

  Future<void> _loadSavedName() async {
    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString('quiz_student_name');
    if (savedName != null && savedName.isNotEmpty && mounted) {
      setState(() => _nameController.text = savedName);
    }
  }

  List<String> get _availableSubjects {
    final subjects = _topics
        .map((t) => (t['subject'] ?? '').toString())
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();
    return ['All', ...subjects];
  }

  List get _filteredTopics {
    if (_selectedSubjectFilter == 'All') return _topics;
    return _topics
        .where((t) => t['subject'] == _selectedSubjectFilter)
        .toList();
  }

  Future<void> _loadTopics() async {
    setState(() => _loadingTopics = true);
    try {
      final list = await QuizApiService.fetchTopics();
      setState(() {
        _topics = list;
        _selectedSubjectFilter = 'All';

        // Agar challenge link se aaye hain toh wahi topic auto-select karo
        if (widget.initialTopic != null &&
            _topics.any((t) => t['topic'] == widget.initialTopic)) {
          final match = _topics.firstWhere(
            (t) => t['topic'] == widget.initialTopic,
          );
          _selectedTopic = match['topic'];
          _selectedSubject = match['subject'];
          _selectedSubjectFilter = match['subject'];
        } else if (_topics.isNotEmpty) {
          _selectedTopic = _topics.first['topic'];
          _selectedSubject = _topics.first['subject'];
        } else {
          _selectedTopic = 'All';
          _selectedSubject = 'All';
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error loading topics: $e')));
      }
    } finally {
      if (mounted) setState(() => _loadingTopics = false);
    }
  }

  void _onSubjectChanged(String subject) {
    setState(() {
      _selectedSubjectFilter = subject;
      final filtered = _filteredTopics;
      if (filtered.isNotEmpty) {
        _selectedTopic = filtered.first['topic'];
        _selectedSubject = filtered.first['subject'];
      } else {
        _selectedTopic = 'All';
        _selectedSubject = subject;
      }
    });
  }

  Future<void> _startExam() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your name before starting!'),
        ),
      );
      return;
    }

    // Save name for next time
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('quiz_student_name', name);

    setState(() => _startingExam = true);
    try {
      final questions = await QuizApiService.fetchQuestions(
        topic: _selectedTopic,
        limit: _selectedLimit,
      );

      if (questions.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No questions found! Upload from Admin Panel.'),
            ),
          );
        }
        return;
      }

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => QuizExamScreen(
              studentName: name,
              subject: _selectedSubject,
              topic: _selectedTopic,
              questions: questions,
              initialHindi: _isHindiDefault,
              isPracticeMode: _isPracticeMode,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to start exam: $e')));
      }
    } finally {
      if (mounted) setState(() => _startingExam = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredTopics = _filteredTopics;
    final dropdownValue =
        filteredTopics.any((t) => t['topic'] == _selectedTopic)
        ? _selectedTopic
        : 'All';

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: const Text(
          'SSC CBT Quiz Hub',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Topics',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadTopics,
          ),
          IconButton(
            tooltip: 'Admin Panel',
            icon: const Icon(Icons.lock_outline_rounded),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const QuizAdminScreen()),
              );
              _loadTopics();
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Challenge Banner (Only when opened via Challenge Link)
                  if (widget.challengedBy != null &&
                      widget.challengedBy!.trim().isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFF59E0B)),
                      ),
                      child: Row(
                        children: [
                          const Text('🏆', style: TextStyle(fontSize: 22)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${widget.challengedBy} ne aapko challenge kiya hai! Kya aap inse better score kar sakte hain?',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                                color: Color(0xFF92400E),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  Text(
                    _isPracticeMode
                        ? 'SSC Practice Mode'
                        : 'SSC Live Exam Mode',
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isPracticeMode
                        ? 'Instant Answer & Explanation | No Timer | Live EN/HI Switch'
                        : 'Marking: +2 Correct | -0.50 Wrong | Live EN/HI Switch',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Student Name
                  const Text(
                    'Your Name',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      hintText: 'Enter your full name...',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Subject Filter Chips
                  if (!_loadingTopics && _availableSubjects.length > 1) ...[
                    const Text(
                      'Filter by Subject',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _availableSubjects.map((subj) {
                        final selected = _selectedSubjectFilter == subj;
                        return ChoiceChip(
                          label: Text(
                            subj,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          selected: selected,
                          selectedColor: const Color(0xFF0F172A),
                          onSelected: (_) => _onSubjectChanged(subj),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // Topic Selector
                  const Text(
                    'Select Topic',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _loadingTopics
                      ? const LinearProgressIndicator()
                      : DropdownButtonFormField<String>(
                          value: dropdownValue,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items: [
                            if (_selectedSubjectFilter == 'All')
                              const DropdownMenuItem(
                                value: 'All',
                                child: Text('All Mixed Topics'),
                              ),
                            ...filteredTopics.map(
                              (t) => DropdownMenuItem<String>(
                                value: t['topic'],
                                child: Text(
                                  '${t['subject']} — ${t['topic']} (${t['count']} Qs)',
                                ),
                              ),
                            ),
                          ],
                          onChanged: (val) {
                            if (val == null) return;
                            setState(() {
                              _selectedTopic = val;
                              final match = filteredTopics.where(
                                (t) => t['topic'] == val,
                              );
                              _selectedSubject = match.isNotEmpty
                                  ? match.first['subject']
                                  : 'All';
                            });
                          },
                        ),
                  const SizedBox(height: 18),

                  // Question Count Chips
                  const Text(
                    'Number of Questions',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    children: [10, 20, 50, 100].map((num) {
                      final selected = _selectedLimit == num;
                      return ChoiceChip(
                        label: Text(
                          '$num Qs',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: selected
                                ? Colors.white
                                : const Color(0xFF0F172A),
                          ),
                        ),
                        selected: selected,
                        selectedColor: const Color(0xFF4F46E5),
                        onSelected: (_) => setState(() => _selectedLimit = num),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),

                  // Default Language
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Default Language',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF334155),
                        ),
                      ),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('English')),
                          ButtonSegment(value: true, label: Text('हिंदी')),
                        ],
                        selected: {_isHindiDefault},
                        onSelectionChanged: (s) =>
                            setState(() => _isHindiDefault = s.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Quiz Mode
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Quiz Mode',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF334155),
                        ),
                      ),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('Exam')),
                          ButtonSegment(value: true, label: Text('Practice')),
                        ],
                        selected: {_isPracticeMode},
                        onSelectionChanged: (val) =>
                            setState(() => _isPracticeMode = val.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),

                  // Start Button
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4F46E5),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _startingExam ? null : _startExam,
                    child: _startingExam
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            _isPracticeMode
                                ? 'Start Practice →'
                                : 'Start Live Exam →',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
