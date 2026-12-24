import 'dart:math';

import 'package:flutter/material.dart';

import 'typing/speed_test_tab.dart';
import 'typing/ssc_exam_tab.dart';
import 'typing/typing_models.dart';
import 'typing/word_rush_tab.dart';

export 'typing/typing_models.dart';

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
      setState(() => _bestRushScore = score);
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

  Widget _summaryPill(String title, String value, Color color, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withAlpha(46)),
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
          builder: (sheetContext, scrollController) {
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
                            Navigator.pop(sheetContext);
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
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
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
            SpeedTestTab(soundEnabled: _soundEnabled, onComplete: _addRecord),
            SscExamTab(soundEnabled: _soundEnabled, onComplete: _addRecord),
            WordRushTab(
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
