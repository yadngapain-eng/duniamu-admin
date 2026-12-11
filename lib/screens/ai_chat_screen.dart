import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api_service.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final controller = TextEditingController();
  final scrollController = ScrollController();
  List<Map<String, String>> messages = [];
  String? provider;
  String? apiKey;
  bool isLoading = false;
  bool isSetup = true;
  String? lastModel;

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      provider = prefs.getString('ai_provider');
      apiKey = prefs.getString('ai_key');
      isSetup = provider == null || apiKey == null;
    });
    if (provider != null) {
      setState(() {
        messages.add({'role': 'assistant', 'content': 'Halo! Saya adalah penulis novel profesional Anda. Silakan ketik ide cerita atau instruksi (misal: "Tulis novel horor di kosan"), dan saya akan langsung menuliskan ceritanya di sini.'});
      });
    }
  }

  Future<void> detectProvider(String key) async {
    final data = await ApiService.post('/../admin/ai_detect', {'api_key': key});
    if (data['ok'] == true) {
      setState(() => provider = data['provider']);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('ai_provider', data['provider']);
    }
  }

  Future<void> saveApiKey() async {
    final keyController = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('🔑 Setup AI'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Masukkan API key. Provider akan dideteksi otomatis.', style: TextStyle(fontSize: 12)),
            const SizedBox(height: 12),
            TextField(
              controller: keyController,
              decoration: const InputDecoration(
                labelText: 'API Key',
                hintText: 'sk-... / gsk_... / AIza...',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              if (keyController.text.isEmpty) return;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('ai_key', keyController.text);
              await detectProvider(keyController.text);
              if (mounted) Navigator.pop(context);
              loadSettings();
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> sendMessage() async {
    if (controller.text.isEmpty || provider == null) return;
    
    final userMsg = controller.text;
    setState(() {
      messages.add({'role': 'user', 'content': userMsg});
      controller.clear();
      isLoading = true;
    });
    scrollDown();

    // SYSTEM PROMPT TEGAS: Paksa AI jadi penulis, larang meta-teks
    final systemPrompt = "Anda adalah penulis novel profesional. Tugas Anda HANYA menulis teks cerita fiksi berdasarkan permintaan user. DILARANG memberikan instruksi UI, saran tombol, atau meta-teks seperti 'Silakan klik tombol'. Jika user meminta novel, langsung tulis isi babnya secara detail dan panjang.\n\nPermintaan User: ";
    
    final history = messages.sublist(0, messages.length - 1);
    
    final data = await ApiService.post('/../admin/ai_chat', {
      'message': '$systemPrompt$userMsg',
      'provider': provider,
      'api_key': apiKey,
      'history': history,
    });

    if (mounted) {
      setState(() {
        isLoading = false;
        if (data['ok'] == true) {
          messages.add({'role': 'assistant', 'content': data['response']});
          lastModel = data['model_used'];
        } else {
          messages.add({'role': 'assistant', 'content': '❌ Error: ${data['error']}'});
        }
      });
      scrollDown();
    }
  }

  void scrollDown() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isSetup ? 'Setup AI' : 'AI Penulis ($provider)', style: const TextStyle(fontSize: 16)),
            if (lastModel != null)
              Text('Model: $lastModel', style: const TextStyle(fontSize: 10, color: Colors.white70)),
          ],
        ),
        backgroundColor: const Color(0xFF4F46E5),
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.settings), onPressed: saveApiKey),
        ],
      ),
      body: isSetup
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.smart_toy, size: 80, color: Color(0xFF4F46E5)),
                    const SizedBox(height: 16),
                    const Text('Setup AI Provider', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text('Masukkan API key AI.', textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: saveApiKey,
                      icon: const Icon(Icons.key),
                      label: const Text('Masukkan API Key'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4F46E5),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.all(12),
                    itemCount: messages.length,
                    itemBuilder: (_, i) {
                      final msg = messages[i];
                      final isUser = msg['role'] == 'user';
                      return Align(
                        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
                          decoration: BoxDecoration(
                            color: isUser ? const Color(0xFF4F46E5) : Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            msg['content'] ?? '',
                            style: TextStyle(
                              color: isUser ? Colors.white : Colors.black87,
                              height: 1.5,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          decoration: const InputDecoration(
                            hintText: 'Ketik ide cerita... (misal: Tulis novel horor)',
                            border: InputBorder.none,
                          ),
                          onSubmitted: (_) => sendMessage(),
                        ),
                      ),
                      IconButton(
                        icon: isLoading
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.send, color: Color(0xFF4F46E5)),
                        onPressed: isLoading ? null : sendMessage,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
