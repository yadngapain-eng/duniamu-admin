import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../api_service.dart';

class WithdrawsScreen extends StatefulWidget {
  const WithdrawsScreen({super.key});
  @override
  State<WithdrawsScreen> createState() => _WithdrawsScreenState();
}

class _WithdrawsScreenState extends State<WithdrawsScreen> {
  List<dynamic> withdraws = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadWithdraws();
  }

  Future<void> loadWithdraws() async {
    setState(() => isLoading = true);
    final data = await ApiService.get('/withdraws');
    if (mounted) {
      setState(() {
        withdraws = data['ok'] == true ? (data['withdrawals'] ?? []) : [];
        isLoading = false;
      });
    }
  }

  Future<void> finish(String id, String status) async {
    await ApiService.post('/finish_withdraw', {'id': id, 'status': status});
    loadWithdraws();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('💸 Withdraw Requests'),
        backgroundColor: const Color(0xFF4F46E5),
        foregroundColor: Colors.white,
        actions: [IconButton(onPressed: loadWithdraws, icon: const Icon(Icons.refresh))],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF4F46E5)))
          : withdraws.isEmpty
              ? const Center(child: Text('Belum ada withdraw'))
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: withdraws.length,
                  itemBuilder: (_, i) {
                    final w = withdraws[i];
                    final status = w['status'] ?? 'PENDING';
                    final color = status == 'SUCCESS' ? Colors.green : status == 'REJECTED' ? Colors.red : Colors.orange;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(w['user_name'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                                  child: Text(status, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                            Text(w['user_email'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            const SizedBox(height: 8),
                            Text('${w['amount']} koin → ${w['method']} (${w['account']})',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            if (status == 'PENDING') ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => finish(w['id'], 'SUCCESS'),
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                      child: const Text('Selesai', style: TextStyle(color: Colors.white)),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => finish(w['id'], 'REJECTED'),
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                      child: const Text('Tolak', style: TextStyle(color: Colors.white)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
