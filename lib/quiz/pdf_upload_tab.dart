import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class PdfUploadTab extends StatefulWidget {
  final String baseUrl; // e.g., 'https://aapka-backend.onrender.com'
  const PdfUploadTab({super.key, required this.baseUrl});

  @override
  State<PdfUploadTab> createState() => _PdfUploadTabState();
}

class _PdfUploadTabState extends State<PdfUploadTab> {
  final _pinCtrl = TextEditingController();
  final _subjectCtrl = TextEditingController();
  final _topicCtrl = TextEditingController();

  Uint8List? _pdfBytes;
  String? _pdfName;
  bool _isUploading = false;
  String? _statusMsg;
  bool _isError = false;

  Future<void> _pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: true,
    );
    if (result != null && result.files.single.bytes != null) {
      setState(() {
        _pdfBytes = result.files.single.bytes;
        _pdfName = result.files.single.name;
        _statusMsg = null;
      });
    }
  }

  Future<void> _uploadPdf() async {
    if (_pdfBytes == null ||
        _pinCtrl.text.trim().isEmpty ||
        _subjectCtrl.text.trim().isEmpty ||
        _topicCtrl.text.trim().isEmpty) {
      setState(() {
        _isError = true;
        _statusMsg = 'PIN, Subject, Topic aur PDF sab zaroori hain.';
      });
      return;
    }

    setState(() {
      _isUploading = true;
      _isError = false;
      _statusMsg =
          'Gemini PDF se questions nikal raha hai... (15–30 sec lagenge)';
    });

    try {
      final uri = Uri.parse('${widget.baseUrl}/api/quiz/upload-pdf');
      final request = http.MultipartRequest('POST', uri);
      request.fields['adminPin'] = _pinCtrl.text.trim();
      request.fields['subject'] = _subjectCtrl.text.trim();
      request.fields['topic'] = _topicCtrl.text.trim();
      request.files.add(
        http.MultipartFile.fromBytes(
          'pdf',
          _pdfBytes!,
          filename: _pdfName ?? 'quiz.pdf',
        ),
      );

      final streamedRes = await request.send();
      final response = await http.Response.fromStream(streamedRes);
      final data = jsonDecode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          data['success'] == true) {
        setState(() {
          _isError = false;
          _statusMsg = '✅ ${data['message']}';
          _pdfBytes = null;
          _pdfName = null;
        });
      } else {
        setState(() {
          _isError = true;
          _statusMsg =
              '❌ ${data['message'] ?? data['error'] ?? 'Upload failed'}';
        });
      }
    } catch (e) {
      setState(() {
        _isError = true;
        _statusMsg = '❌ Error: $e';
      });
    } finally {
      setState(() => _isUploading = false);
    }
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    _subjectCtrl.dispose();
    _topicCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _pinCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Secret Admin PIN',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _subjectCtrl,
            decoration: const InputDecoration(
              labelText: 'Subject (e.g., Polity, History)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _topicCtrl,
            decoration: const InputDecoration(
              labelText: 'Topic (e.g., Fundamental Rights)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _isUploading ? null : _pickPdf,
            icon: const Icon(Icons.picture_as_pdf_rounded),
            label: Text(
              _pdfName == null ? 'Select Quiz PDF' : 'Selected: $_pdfName',
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _isUploading ? null : _uploadPdf,
            icon: _isUploading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.cloud_upload_rounded),
            label: Text(
              _isUploading ? 'Processing PDF...' : 'Upload PDF to MongoDB',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          if (_statusMsg != null) ...[
            const SizedBox(height: 15),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _isError
                    ? const Color(0xFFFEE2E2)
                    : const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _statusMsg!,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _isError
                      ? const Color(0xFFDC2626)
                      : const Color(0xFF16A34A),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
