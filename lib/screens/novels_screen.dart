import 'package:flutter/material.dart';
import '../api_service.dart';

class NovelsScreen extends StatefulWidget {
  const NovelsScreen({super.key});
  @override
  State<NovelsScreen> createState() => _NovelsScreenState();
}

class _NovelsScreenState extends State<NovelsScreen> {
  List<dynamic> novels = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadNovels();
  }

  Future<void> loadNovels() async {
    setState(() => isLoading = true);
    final res = await http_get_public_novels();
    if (mounted) {
      setState(() {
        novels = res;
        isLoading = false;
      });
    }
  }

  Future<List<dynamic>> http_get_public_novels() async {
    try {
      final res = await ApiService.get('/../novels');
      return res['novels'] ?? [];
    } catch (_) {
      return [];
    }
  }

  Future<void> deleteNovel(String id) async {
    if (!mounted) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Novel?'),
        content: const Text('Semua chapter akan ikut terhapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ApiService.post('/delete_novel', {'id': id});
      loadNovels();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📚 Kelola Novel'),
        backgroundColor: const Color(0xFF4F46E5),
        foregroundColor: Colors.white,
        actions: [IconButton(onPressed: loadNovels, icon: const Icon(Icons.refresh))],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF4F46E5)))
          : novels.isEmpty
              ? const Center(child: Text('Belum ada novel'))
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: novels.length,
                  itemBuilder: (_, i) {
                    final n = novels[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: n['cover'] != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.network(n['cover'], width: 40, height: 60, fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(Icons.book)),
                              )
                            : const Icon(Icons.book),
                        title: Text(n['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${n['author']} • ${n['category']}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => deleteNovel(n['id']),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
