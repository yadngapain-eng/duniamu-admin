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
  bool isGeneratingNovel = false;
  Map<String, dynamic>? pendingNovel;
  String? lastModel;
  List<String> availableModels = [];

  @override
  void initState() {
    super.initState();
    loadSettings();
    _loadPendingNovel();
  }


  Future<void> _savePendingNovel() async {
    final prefs = await SharedPreferences.getInstance();
    if (pendingNovel != null) {
      await prefs.setString('draft_novel', jsonEncode(pendingNovel));
    } else {
      await prefs.remove('draft_novel');
    }
  }

  Future<void> _loadPendingNovel() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('draft_novel');
    if (raw != null) {
      try {
        setState(() {
          pendingNovel = jsonDecode(raw) as Map<String, dynamic>;
        });
        messages.add({'role': 'assistant', 'content': '📂 Draf novel sebelumnya berhasil dimuat. Anda bisa melanjutkan bab atau menyimpannya.'});
      } catch (e) {
        print('Gagal load draft: $e');
      }
    }
  }

    Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      provider = prefs.getString('ai_provider');
      apiKey = prefs.getString('ai_key');
      isSetup = provider == null || apiKey == null;
    });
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

    final history = messages.sublist(0, messages.length - 1);
    final data = await ApiService.post('/../admin/ai_chat', {
      'message': userMsg,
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
          messages.add({'role': 'assistant', 'content': '❌ Error: ${data['error']}\n\nCoba:\n1. Ganti API key di ⚙️\n2. Tunggu beberapa menit\n3. Cek quota provider'});
        }
      });
      scrollDown();
    }
  }

  Future<void> generateNovel() async {
    final promptController = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('📝 Generate Novel'),
        content: TextField(
          controller: promptController,
          decoration: const InputDecoration(
            labelText: 'Ide cerita',
            hintText: 'Kos hantu Jakarta...',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, promptController.text),
            child: const Text('Generate'),
          ),
        ],
      ),
    );
    
    if (result == null || result.isEmpty) return;
    
    setState(() {
      isLoading = true;
      isGeneratingNovel = true;
      messages.add({'role': 'user', 'content': '📝 Generate novel: $result'});
    });
    scrollDown();

    // AUTO-PATCH: Instruksi agar AI tidak malas & tidak pakai placeholder
    final enhancedPrompt = "$result\n\n[INSTRUKSI SISTEM PENTING: DILARANG KERAS menulis placeholder, ringkasan, atau teks seperti '(lanjutan cerita...)'. Tulis cerita secara penuh, detail, dan mendalam. Perbanyak dialog, deskripsi latar, dan konflik batin. Manfaatkan seluruh batas maksimal token yang tersedia untuk menulis bab yang sangat panjang.]";

    final data = await ApiService.post('/../admin/ai_writer_v2', {
      'prompt': enhancedPrompt,
      'provider': provider,
      'api_key': apiKey,
      'action': 'generate',
    });

    if (mounted) {
      setState(() {
        isLoading = false;
        isGeneratingNovel = false;
        if (data['ok'] == true) {
          pendingNovel = data['novel'];
          _savePendingNovel();
          final novel = data['novel'];
          messages.add({
            'role': 'assistant', 
            'content': '✅ Novel siap!\n\n'
                       '📖 Judul: ${novel['title']}\n'
                       '✍️ Penulis: ${novel['author']}\n'
                       '📂 Kategori: ${novel['category']}\n'
                       '📝 Sinopsis: ${novel['synopsis']}\n'
                       '📄 Bab: ${novel['chapters'].length}\n\n'
                       'Setuju ditambahkan ke database?'
          });
        } else {
          messages.add({'role': 'assistant', 'content': '❌ Gagal: ${data['error']}'});
        }
      });
      scrollDown();
    }
  }

  Future<void> confirmAddNovel() async {
    if (pendingNovel == null) return;
    setState(() => isLoading = true);
    
    final data = await ApiService.post('/../admin/ai_writer_v2', {
      'action': 'save',
      'novel': pendingNovel,
    });
    
    if (mounted) {
      setState(() {
        isLoading = false;
        if (data['ok'] == true) {
          messages.add({'role': 'assistant', 'content': '✅ Novel berhasil ditambahkan! ID: ${data['novel_id']}'});
          pendingNovel = null;
          _savePendingNovel();
        } else {
          messages.add({'role': 'assistant', 'content': '❌ Gagal: ${data['error']}'});
        }
      });
      scrollDown();
    }
  }

  Future<void> _continueNovel() async {
    if (pendingNovel == null) return;
    setState(() => isLoading = true);
    final lastChapter = pendingNovel!['chapters'].last;
    final nextChapterNum = pendingNovel!['chapters'].length + 1;
    
    final prompt = """Anda adalah penulis novel profesional. Tugas Anda HANYA menulis teks cerita fiksi. DILARANG memberikan instruksi, saran, atau meta-teks apapun. Lanjutkan cerita berikut ke Bab $nextChapterNum. Langsung tulis isi ceritanya.

Judul: ${pendingNovel!['title']}
Sinopsis: ${pendingNovel!['synopsis'] ?? ''}

Isi bab sebelumnya:
${lastChapter['content']}

Tulis isi lengkap untuk Bab $nextChapterNum sekarang:""";
    
    final data = await ApiService.post('/../admin/ai_chat', {
      'message': prompt,
      'provider': provider,
      'api_key': apiKey,
      'history': [],
    });
    
    if (mounted) {
      setState(() {
        isLoading = false;
        if (data['ok'] == true) {
          pendingNovel!['chapters'].add({
            'title': 'Bab $nextChapterNum: Lanjutan',
            'content': data['response'],
          });
          _savePendingNovel();
          messages.add({'role': 'assistant', 'content': '✅ Bab $nextChapterNum berhasil ditambahkan! Total bab sekarang: ${pendingNovel!['chapters'].length}'});
        } else {
          messages.add({'role': 'assistant', 'content': '❌ Gagal lanjut bab: ${data['error']}'});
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
            Text(isSetup ? 'Setup AI' : 'AI Chat ($provider)', style: const TextStyle(fontSize: 16)),
            if (lastModel != null) Text('Model: $lastModel', style: const TextStyle(fontSize: 10, color: Colors.white70)),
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
                    const Text('Masukkan API key AI. Provider akan dideteksi otomatis.', textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    const Text('Contoh: gsk_... (Groq), AIza... (Gemini), sk-... (OpenAI)',
                        style: TextStyle(fontSize: 11, color: Colors.grey), textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: saveApiKey,
                      icon: const Icon(Icons.key),
                      label: const Text('Masukkan API Key'),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4F46E5), foregroundColor: Colors.white, padding: const EdgeInsets.all(16)),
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
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
                          decoration: BoxDecoration(
                            color: isUser ? const Color(0xFF4F46E5) : Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            msg['content'] ?? '',
                            style: TextStyle(color: isUser ? Colors.white : Colors.black87, height: 1.5),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (pendingNovel != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    color: Colors.green.shade50,
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.green),
                        const SizedBox(width: 8),
                        const Expanded(child: Text('Tambahkan novel?', style: TextStyle(fontWeight: FontWeight.bold))),
                        ElevatedButton.icon(
                    onPressed: isLoading ? null : _continueNovel, 
                    icon: const Icon(Icons.add, size: 16), 
                    label: const Text('Lanjut Bab'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(onPressed: confirmAddNovel, child: const Text('Ya')),
                        const SizedBox(width: 8),
                        TextButton(onPressed: () {
                    setState(() => pendingNovel = null);
                    _savePendingNovel();
                  }, child: const Text('Hapus Draft')),
                      ],
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)]),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.auto_awesome, color: Color(0xFF4F46E5)),
                        onPressed: isGeneratingNovel ? null : generateNovel,
                        tooltip: 'Generate Novel',
                      ),
                      Expanded(
                        child: TextField(
                          controller: controller,
                          decoration: const InputDecoration(hintText: 'Ketik pesan...', border: InputBorder.none),
                          onSubmitted: (_) => sendMessage(),
                        ),
                      ),
                      IconButton(
                        icon: isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send, color: Color(0xFF4F46E5)),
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
