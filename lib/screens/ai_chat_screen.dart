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
  
  // State untuk menyimpan novel sementara sebelum disimpan ke DB
  Map<String, dynamic>? pendingNovel; 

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
        messages.add({
          'role': 'assistant', 
          'content': 'Halo! Saya adalah agen AI Anda.\n\nAnda bisa menggunakan perintah berikut di chat:\n1️⃣ Generate novel: [ide cerita]\n2️⃣ Lanjut bab\n3️⃣ Tambahkan ke database\n4️⃣ Hapus draft'
        });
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
    final lowerMsg = userMsg.toLowerCase().trim();

    setState(() {
      messages.add({'role': 'user', 'content': userMsg});
      controller.clear();
      isLoading = true;
    });
    scrollDown();

    // ==========================================
    // 1. PERINTAH: GENERATE NOVEL
    // ==========================================
    if (lowerMsg.startsWith('generate novel:') || lowerMsg.startsWith('tulis novel:')) {
      final prompt = userMsg.substring(userMsg.indexOf(':') + 1).trim();
      
      final data = await ApiService.post('/../admin/ai_writer_v2', {
        'prompt': prompt,
        'provider': provider,
        'api_key': apiKey,
        'action': 'generate',
      });

      if (mounted) {
        setState(() {
          if (data['ok'] == true) {
            pendingNovel = data['novel'];
            final novel = data['novel'];
            messages.add({
              'role': 'assistant', 
              'content': '✅ Draft Novel Dibuat!\n\n📖 Judul: ${novel['title']}\n📂 Kategori: ${novel['category']}\n\nBab 1:\n${novel['chapters'][0]['content']}\n\n_(Ketik "Lanjut bab" untuk menambah panjang, atau "Tambahkan ke database" untuk menyimpan.)_'
            });
          } else {
            messages.add({'role': 'assistant', 'content': '❌ Gagal: ${data['error']}'});
          }
        });
        scrollDown();
      }
    } 
    // ==========================================
    // 2. PERINTAH: SIMPAN KE DATABASE
    // ==========================================
    else if (lowerMsg.contains('tambahkan ke database') || lowerMsg.contains('simpan ke database') || lowerMsg.contains('simpan novel')) {
      if (pendingNovel == null) {
        setState(() {
          messages.add({'role': 'assistant', 'content': '❌ Tidak ada draft novel yang aktif. Silakan ketik "Generate novel: [ide]" dulu.'});
        });
        scrollDown();
      } else {
        final data = await ApiService.post('/../admin/ai_writer_v2', {
          'action': 'save',
          'novel': pendingNovel,
        });

        if (mounted) {
          setState(() {
            if (data['ok'] == true) {
              messages.add({'role': 'assistant', 'content': '✅ Novel berhasil ditambahkan ke database! ID: ${data['novel_id']}'});
              pendingNovel = null; // Reset setelah disimpan
            } else {
              messages.add({'role': 'assistant', 'content': '❌ Gagal simpan: ${data['error']}'});
            }
          });
          scrollDown();
        }
      }
    }
    // ==========================================
    // 3. PERINTAH: LANJUT BAB
    // ==========================================
    else if (lowerMsg.startsWith('lanjut bab') || lowerMsg.contains('lanjutkan bab')) {
      if (pendingNovel == null) {
        setState(() {
          messages.add({'role': 'assistant', 'content': '❌ Tidak ada draft novel. Silakan "Generate novel:" dulu.'});
        });
        scrollDown();
      } else {
        final lastChapter = pendingNovel!['chapters'].last;
        final nextNum = pendingNovel!['chapters'].length + 1;
        final prompt = "Anda adalah penulis novel profesional. Tulis Bab $nextNum secara detail dan panjang (minimal 1000 kata). Lanjutan dari bab sebelumnya: ${lastChapter['content']}. DILARANG pakai placeholder atau ringkasan, tulis cerita secara penuh.";

        final data = await ApiService.post('/../admin/ai_chat', {
          'message': prompt,
          'provider': provider,
          'api_key': apiKey,
          'history': [],
        });

        if (mounted) {
          setState(() {
            if (data['ok'] == true) {
              pendingNovel!['chapters'].add({
                'title': 'Bab $nextNum: Lanjutan',
                'content': data['response'],
              });
              messages.add({'role': 'assistant', 'content': '✅ Bab $nextNum Ditambahkan!\n\n${data['response']}\n\n_(Ketik "Lanjut bab" lagi atau "Tambahkan ke database")_'});
            } else {
              messages.add({'role': 'assistant', 'content': '❌ Gagal lanjut: ${data['error']}'});
            }
          });
          scrollDown();
        }
      }
    }
    // ==========================================
    // 4. PERINTAH: HAPUS DRAFT
    // ==========================================
    else if (lowerMsg.contains('hapus draft') || lowerMsg == 'batal') {
      setState(() {
        pendingNovel = null;
        messages.add({'role': 'assistant', 'content': '🗑️ Draft novel berhasil dihapus dari memori.'});
      });
      scrollDown();
    }
    // ==========================================
    // 5. CHAT BIASA
    // ==========================================
    else {
      final systemPrompt = "Anda adalah penulis novel profesional. Tugas Anda HANYA menulis teks cerita fiksi berdasarkan permintaan user. DILARANG memberikan instruksi UI atau meta-teks. Jika user meminta novel, langsung tulis isi babnya.\n\nPermintaan User: ";
      final history = messages.sublist(0, messages.length - 1);
      
      final data = await ApiService.post('/../admin/ai_chat', {
        'message': '$systemPrompt$userMsg',
        'provider': provider,
        'api_key': apiKey,
        'history': history,
      });

      if (mounted) {
        setState(() {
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

    setState(() => isLoading = false);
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
            if (pendingNovel != null)
              const Text('📝 Draft Aktif (Belum disimpan)', style: TextStyle(fontSize: 10, color: Colors.yellow)),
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
                            hintText: 'Ketik perintah atau ide cerita...',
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
