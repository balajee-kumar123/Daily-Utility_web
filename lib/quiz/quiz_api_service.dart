import 'dart:convert';
import 'package:http/http.dart' as http;

class QuizApiService {
  // APNA RENDER BACKEND URL YAHAN DALEN (bina last slash '/' ke)
  static const String baseUrl = 'https://daily-utility-backend.onrender.com';

  static Future<List> fetchTopics() async {
    final res = await http.get(Uri.parse('$baseUrl/topics'));
    final data = jsonDecode(res.body);
    if (res.statusCode == 200 && data['success'] == true) {
      return List.from(data['topics']);
    }
    throw Exception(data['message'] ?? 'Failed to load topics');
  }

  static Future<List> fetchQuestions({
    required String topic,
    required int limit,
  }) async {
    final uri = Uri.parse('$baseUrl/questions').replace(queryParameters: {
      'topic': topic,
      'limit': limit.toString(),
    });
    final res = await http.get(uri);
    final data = jsonDecode(res.body);
    if (res.statusCode == 200 && data['success'] == true) {
      return List.from(data['questions']);
    }
    throw Exception(data['message'] ?? 'Failed to load questions');
  }

  static Future<void> submitResult({
    required String studentName,
    required String subject,
    required String topic,
    required int totalQuestions,
    required int correct,
    required int wrong,
    required int unattempted,
    required double score,
    required int timeTakenSeconds,
  }) async {
    await http.post(
      Uri.parse('$baseUrl/submit'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'studentName': studentName,
        'subject': subject,
        'topic': topic,
        'totalQuestions': totalQuestions,
        'correct': correct,
        'wrong': wrong,
        'unattempted': unattempted,
        'score': score,
        'timeTakenSeconds': timeTakenSeconds,
      }),
    );
  }

  static Future<String> bulkUploadQuestions({
    required String adminPin,
    required List<dynamic> questions,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/bulk-upload'),
      headers: {
        'Content-Type': 'application/json',
        'x-admin-pin': adminPin,
      },
      body: jsonEncode({'questions': questions}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode == 201 && data['success'] == true) {
      return data['message'] ?? 'Uploaded successfully!';
    }
    throw Exception(data['message'] ?? 'Upload failed');
  }

  static Future<List> fetchResults() async {
    final res = await http.get(Uri.parse('$baseUrl/results'));
    final data = jsonDecode(res.body);
    if (res.statusCode == 200 && data['success'] == true) {
      return List.from(data['results']);
    }
    throw Exception(data['message'] ?? 'Failed to load results');
  }
}