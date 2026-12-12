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
    // Gunakan isAdmin: false untuk memanggil endpoint publik /api/novels
    final res = await ApiService.get('/novels', isAdmin: false);
    if (mounted) {
      setState(() {
        if (res['ok'] == true) novels = res['novels'] ?? [];
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Center(child: CircularProgressIndicator());
    if (novels.isEmpty) return const Center(child: Text('Belum ada novel.'));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: novels.length,
      itemBuilder: (context, i) {
        final n = novels[i];
        return Card(
          child: ListTile(
            leading: n['cover'] != null ? Image.network(n['cover'], width: 40, height: 60, fit: BoxFit.cover, errorBuilder: (_,__,___) => const Icon(Icons.book)) : const Icon(Icons.book),
            title: Text(n['title'] ?? 'Tanpa Judul'),
            subtitle: Text('${n['author'] ?? 'Admin'} | ${n['category'] ?? 'Umum'}'),
            trailing: IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Hapus Novel?'),
                    content: Text('Yakin ingin menghapus "${n['title']}"?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
                      ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
                    ],
                  ),
                );
                if (confirm == true) {
                  await ApiService.post('/delete_novel', {'id': n['id']});
                  loadNovels();
                }
              },
            ),
          ),
        );
      },
    );
  }
}
