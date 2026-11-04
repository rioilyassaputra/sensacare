import 'package:flutter/material.dart';

import '../core/risk.dart';
import '../data/db.dart';
import 'common.dart';
import 'home.dart';

/// Paginated history with search + category filter chips (Wireframe L.8 & §2.1.4.6).
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryState();
}

class _HistoryState extends State<HistoryScreen> {
  final _q = TextEditingController();
  String _filter = 'all'; // all | critical | warning | safe | unsynced
  List<Screening>? _items;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final raw = await AppDb.list(q: _q.text.trim());
    final filtered = raw.where((s) {
      return switch (_filter) {
        'critical' => s.level == RiskLevel.critical,
        'warning' => s.level == RiskLevel.warning,
        'safe' => s.level == RiskLevel.safe,
        'unsynced' => !s.synced,
        _ => true,
      };
    }).toList();
    if (mounted) setState(() => _items = filtered);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(children: [
              Text('Riwayat Pemeriksaan', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              if (_items != null) Text('${_items!.length} pasien', style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _q,
              onChanged: (_) => _load(),
              decoration: InputDecoration(
                  hintText: 'Cari nama pasien / tenda / gejala…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _q.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _q.clear();
                            _load();
                          })
                      : null),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              for (final (key, label) in [
                ('all', 'Semua'),
                ('critical', 'Kritis'),
                ('warning', 'Waspada'),
                ('safe', 'Aman'),
                ('unsynced', 'Belum Sync'),
              ]) ...[
                ChoiceChip(
                  label: Text(label),
                  selected: _filter == key,
                  onSelected: (_) {
                    setState(() => _filter = key);
                    _load();
                  },
                ),
                const SizedBox(width: 8),
              ],
            ]),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _items == null
                ? const Center(child: CircularProgressIndicator())
                : _items!.isEmpty
                    ? Center(child: Text('Tidak ada data skrining yang cocok', style: Theme.of(context).textTheme.bodySmall))
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          itemCount: _items!.length,
                          itemBuilder: (_, i) {
                            final s = _items![i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Dismissible(
                                key: Key(s.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  decoration: BoxDecoration(
                                    color: C.critical.withValues(alpha: .15),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: const Icon(Icons.delete_outline, color: C.critical),
                                ),
                                confirmDismiss: (_) async {
                                  return await showDialog<bool>(
                                        context: context,
                                        builder: (c) => AlertDialog(
                                          title: const Text('Hapus Skrining?'),
                                          content: const Text('Data ini akan dihapus permanen dari penyimpanan lokal terenkripsi.'),
                                          actions: [
                                            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
                                            TextButton(
                                                onPressed: () => Navigator.pop(c, true),
                                                child: const Text('Hapus', style: TextStyle(color: C.critical))),
                                          ],
                                        ),
                                      ) ??
                                      false;
                                },
                                onDismissed: (_) async {
                                  await AppDb.delete(s.id);
                                  _load();
                                },
                                child: Card(
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                    leading: CircleAvatar(
                                        backgroundColor: s.level.color.withValues(alpha: .2),
                                        child: Icon(s.level.icon, color: s.level.color, size: 22)),
                                    title: Text(s.patientName, style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                                    subtitle: Text(
                                        '${s.celsius.toStringAsFixed(1)} °C • ${(s.koplik * 100).toInt()}% campak • ${s.at.day}/${s.at.month}/${s.at.year}'),
                                    trailing: LevelChip(s.level),
                                    onTap: () async {
                                      await Navigator.push(context, MaterialPageRoute(builder: (_) => ResultDetailScreen(s)));
                                      _load();
                                    },
                                  ),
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
