import 'package:flutter/material.dart';

import '../data/db.dart';
import 'common.dart';
import 'home.dart';

/// Paginated history with search. Proposal wireframe p30.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryState();
}

class _HistoryState extends State<HistoryScreen> {
  final _q = TextEditingController();
  List<Screening>? _items;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await AppDb.list(q: _q.text.trim());
    if (mounted) setState(() => _items = items);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(children: [
              Text('Riwayat Skrining', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              if (_items != null) Text('${_items!.length} data', style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _q,
              onChanged: (_) => _load(),
              decoration: InputDecoration(
                  hintText: 'Cari nama / catatan…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _q.text.isNotEmpty ? IconButton(icon: const Icon(Icons.clear), onPressed: () { _q.clear(); _load(); }) : null),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _items == null
                ? const Center(child: CircularProgressIndicator())
                : _items!.isEmpty
                    ? Center(child: Text('Tidak ada data', style: Theme.of(context).textTheme.bodySmall))
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _items!.length,
                          itemBuilder: (_, i) {
                            final s = _items![i];
                            return Dismissible(
                              key: Key(s.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                color: C.critical.withValues(alpha: .15),
                                child: const Icon(Icons.delete_outline, color: C.critical),
                              ),
                              confirmDismiss: (_) async {
                                return await showDialog<bool>(
                                      context: context,
                                      builder: (c) => AlertDialog(
                                        title: const Text('Hapus Skrining?'),
                                        content: const Text('Data ini akan dihapus secara permanen dari perangkat.'),
                                        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
                                            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus', style: TextStyle(color: C.critical)))],
                                      ),
                                    ) ?? false;
                              },
                              onDismissed: (_) async {
                                await AppDb.delete(s.id);
                                _load();
                              },
                              child: Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                  leading: CircleAvatar(
                                      backgroundColor: s.level.color.withValues(alpha: .2),
                                      child: Icon(s.level.icon, color: s.level.color, size: 22)),
                                  title: Text(s.patientName, overflow: TextOverflow.ellipsis),
                                  subtitle: Text('${s.celsius.toStringAsFixed(1)} °C • ${s.at.day}/${s.at.month}/${s.at.year}'),
                                  trailing: LevelChip(s.level),
                                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ResultDetailScreen(s))),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ]),
      );
}
