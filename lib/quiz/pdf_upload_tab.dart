import 'dart:convert';

import 'package:flutter/material.dart';

import 'quiz_api_service.dart';
import 'pdf_upload_tab.dart';

class QuizAdminScreen extends StatefulWidget {
  const QuizAdminScreen({super.key});

  @override
  State<QuizAdminScreen> createState() => _QuizAdminScreenState();
}

class _QuizAdminScreenState extends State<QuizAdminScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _jsonController = TextEditingController();
  late TabController _tabController;

  bool _uploading = false;
  bool _loadingResults = false;
  List _results = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadResults();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _pinController.dispose();
    _jsonController.dispose();
    super.dispose();
  }

  Future<void> _loadResults() async {
    setState(() => _loadingResults = true);
    try {
      final list = await QuizApiService.fetchResults();
      setState(() => _results = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingResults = false);
    }
  }

  Future<void> _uploadJson() async {
    final pin = _pinController.text.trim();
    final rawJson = _jsonController.text.trim();
    if (pin.isEmpty || rawJson.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter Admin PIN and paste JSON array!')),
      );
      return;
    }

    setState(() => _uploading = true);
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) throw Exception('JSON must be an array [ ... ]');

      final msg = await QuizApiService.bulkUploadQuestions(
        adminPin: pin,
        questions: decoded,
      );
      _jsonController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('✅ $msg')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('❌ Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: const Text(
          'Quiz Admin Panel',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF38BDF8),
          labelColor: Colors.white,
          unselectedLabelColor: const Color(0xFF94A3B8),
          tabs: const [
            Tab(text: 'Bulk Upload JSON'),
            Tab(text: 'Upload PDF'),
            Tab(text: 'Student Scores'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1: BULK UPLOAD JSON
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _pinController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Secret Admin PIN',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _jsonController,
                  maxLines: 14,
                  decoration: InputDecoration(
                    labelText: 'Paste Questions JSON Array [ {...}, {...} ]',
                    alignLabelWithHint: true,
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F46E5),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _uploading ? null : _uploadJson,
                  icon: const Icon(Icons.cloud_upload_rounded),
                  label: Text(
                    _uploading ? 'Uploading...' : 'Upload Questions to MongoDB',
                  ),
                ),
              ],
            ),
          ),

          // TAB 2: UPLOAD PDF
          const PdfUploadTab(
            baseUrl: 'https://daily-utility-backend.onrender.com', // <-- Apna asli Render URL daalo (bina aakhiri / ke)
          ),

          // TAB 3: STUDENT SCORES
          _loadingResults
              ? const Center(child: CircularProgressIndicator())
              : _results.isEmpty
                  ? const Center(child: Text('No student results yet.'))
                  : RefreshIndicator(
                      onRefresh: _loadResults,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(14),
                        itemCount: _results.length,
                        itemBuilder: (_, i) {
                          final r = _results[i];
                          return Card(
                            color: Colors.white,
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: const Color(0xFFEEF2FF),
                                child: Text(
                                  '#${i + 1}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF4F46E5),
                                  ),
                                ),
                              ),
                              title: Text(
                                r['studentName'] ?? 'Unknown',
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                              subtitle: Text(
                                '${r['topic']} • Correct: ${r['correct']} | Wrong: ${r['wrong']}',
                              ),
                              trailing: Text(
                                '${r['score']} pts',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF16A34A),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
        ],
      ),
    );
  }
}