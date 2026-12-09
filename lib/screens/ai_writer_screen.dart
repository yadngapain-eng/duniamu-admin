import 'package:flutter/material.dart';
import '../api_service.dart';

class AiWriterScreen extends StatefulWidget {
  const AiWriterScreen({super.key});
  @override
  State<AiWriterScreen> createState() => _AiWriterScreenState();
}

class _AiWriterScreenState extends State<AiWriterScreen> {
  final controller = TextEditingController();
  bool isGenerating = false;
  String? status;

  Future<void> generate() async {
    if (controller.text.isEmpty) return;
    setState(() {
      isGenerating = true;
      status = 'AI sedang menulis novel... (10-20 detik)';
    });
    final data = await ApiService.post('/ai_writer', {'prompt': controller.text});
    if (mounted) {
      setState(() {
        isGenerating = false;
        if (data['ok'] == true) {
          status = '✅ Berhasil! Novel: ${data['title']}';
          controller.clear();
        } else {
          status = '❌ Gagal: ${data['error']}';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🤖 AI Writer'),
        backgroundColor: const Color(0xFF4F46E5),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Ketik ide cerita, AI akan menulis novelnya:', style: TextStyle(fontSize: 14, color: Colors.grey)),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: 'Contoh: Kosan angker di Jakarta Selatan',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.white,
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: isGenerating ? null : generate,
              icon: isGenerating ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.auto_awesome),
              label: Text(isGenerating ? 'Menulis...' : 'Generate & Simpan'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4F46E5),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(16),
              ),
            ),
            if (status != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: status!.startsWith('✅') ? Colors.green.shade50 : status!.startsWith('❌') ? Colors.red.shade50 : Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(status!, style: const TextStyle(fontSize: 13)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
