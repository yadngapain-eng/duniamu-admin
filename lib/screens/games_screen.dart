import 'package:flutter/material.dart';
import '../api_service.dart';

class GamesScreen extends StatefulWidget {
  const GamesScreen({super.key});
  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  List<dynamic> games = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadGames();
  }

  Future<void> loadGames() async {
    setState(() => isLoading = true);
    final res = await ApiService.get('/games', isAdmin: false); // Ambil dari API publik
    if (mounted) {
      setState(() {
        if (res['ok'] == true) games = res['games'] ?? [];
        isLoading = false;
      });
    }
  }

  void _showAddDialog() {
    final titleCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    final coverCtrl = TextEditingController();
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            title: const Text('Upload Game Baru'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Nama Game')),
                  const SizedBox(height: 8),
                  TextField(controller: urlCtrl, decoration: const InputDecoration(labelText: 'Link Game (.html)')),
                  const SizedBox(height: 8),
                  TextField(controller: coverCtrl, decoration: const InputDecoration(labelText: 'Link Cover (Kosongkan untuk Auto AI)')),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
              ElevatedButton(
                onPressed: isSaving ? null : () async {
                  if (titleCtrl.text.isEmpty || urlCtrl.text.isEmpty) return;
                  setModalState(() => isSaving = true);
                  final res = await ApiService.post('/add_game', {
                    'title': titleCtrl.text,
                    'url': urlCtrl.text,
                    'cover': coverCtrl.text,
                  });
                  if (res['ok'] == true) {
                    if (context.mounted) Navigator.pop(ctx);
                    loadGames();
                  } else {
                    setModalState(() => isSaving = false);
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['error'])));
                  }
                },
                child: isSaving ? const CircularProgressIndicator() : const Text('Upload'),
              )
            ],
          );
        }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: games.length,
              itemBuilder: (context, i) {
                final g = games[i];
                return Card(
                  child: ListTile(
                    leading: Image.network(g['cover'] ?? '', width: 40, height: 40, fit: BoxFit.cover, errorBuilder: (_,__,___) => const Icon(Icons.gamepad)),
                    title: Text(g['title'] ?? 'Game'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () async {
                        await ApiService.post('/delete_game', {'id': g['id']});
                        loadGames();
                      },
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        backgroundColor: const Color(0xFF5E35B1),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
