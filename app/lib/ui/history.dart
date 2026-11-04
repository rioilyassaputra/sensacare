import 'package:flutter/material.dart';

import '../core/risk.dart';
import '../data/db.dart';
import 'common.dart';
import 'patient_detail.dart';

/// Riwayat Skrining Pasien - Sesuai Wireframe Histori_750f8c.png
/// Layout:
/// - Top Search Bar (Rounded container)
/// - Filter row (2 Pill Filter Buttons kiri: 'Semua', 'Suspek Campak' + 1 Filter Button kanan: 'Urutkan')
/// - 2-Column Grid of 6 Patient Cards (Avatar bulat, Nama tebal, Subtitle info umur/posko, Pill Triage)
class HistoryScreen extends StatefulWidget {
  final VoidCallback? onRecordChanged;
  const HistoryScreen({super.key, this.onRecordChanged});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchCtrl = TextEditingController();
  List<Screening> _items = [];
  bool _loading = true;
  String _filter = 'all'; // 'all', 'measles', 'critical'
  bool _sortDesc = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await AppDb.list();
    if (mounted) {
      setState(() {
        _items = list;
        _loading = false;
      });
    }
  }

  List<Screening> get _filtered {
    final q = _searchCtrl.text.trim().toLowerCase();
    var res = _items.where((p) {
      if (q.isNotEmpty) {
        final matches = p.patientName.toLowerCase().contains(q) ||
            p.notes.toLowerCase().contains(q) ||
            p.id.toLowerCase().contains(q);
        if (!matches) return false;
      }
      if (_filter == 'measles') return p.koplik >= 0.5;
      if (_filter == 'critical') return p.level == RiskLevel.critical;
      return true;
    }).toList();

    if (!_sortDesc) {
      res = res.reversed.toList();
    }
    return res;
  }

  @override
  Widget build(BuildContext context) {
    final records = _filtered;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        children: [
          // 1. Search Bar (Rounded Outline)
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFD1D5DB)),
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari nama pasien, posko, atau ID...',
                hintStyle: const TextStyle(fontSize: 13, color: C.muted),
                prefixIcon: const Icon(Icons.search_rounded, color: C.muted),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18, color: C.muted),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 2. Filter Row: 2 Pill Filter Buttons kiri + 1 Sort Button kanan
          Row(
            children: [
              _filterPill('Semua', 'all'),
              const SizedBox(width: 8),
              _filterPill('Suspek Campak', 'measles'),
              const SizedBox(width: 8),
              _filterPill('Kritis', 'critical'),
              const Spacer(),
              // Sort Button kanan
              InkWell(
                onTap: () => setState(() => _sortDesc = !_sortDesc),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFD1D5DB)),
                  ),
                  child: Row(
                    children: [
                      Icon(_sortDesc ? Icons.south_rounded : Icons.north_rounded, size: 14, color: C.ink),
                      const SizedBox(width: 4),
                      Text(_sortDesc ? 'Terbaru' : 'Terlama', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 3. Count indicator
          Text(
            'Menampilkan ${records.length} rekam pasien',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: C.muted),
          ),
          const SizedBox(height: 10),

          // 4. 2-Column Grid of Patient Cards (Wireframe Histori_750f8c.png)
          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
          else if (records.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: const Column(
                children: [
                  Icon(Icons.search_off_rounded, size: 48, color: C.muted),
                  SizedBox(height: 10),
                  Text('Tidak Ada Data yang Cocok', style: TextStyle(fontWeight: FontWeight.w700, color: C.ink)),
                  SizedBox(height: 4),
                  Text('Coba ubah kata kunci pencarian atau filter status di atas.', style: TextStyle(fontSize: 12, color: C.muted), textAlign: TextAlign.center),
                ],
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.95,
              ),
              itemCount: records.length,
              itemBuilder: (context, index) => _patientGridCard(records[index]),
            ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _filterPill(String label, String value) {
    final active = _filter == value;
    return InkWell(
      onTap: () => setState(() => _filter = value),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? C.primaryDark : const Color(0xFFE5E7EB),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : C.ink,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _patientGridCard(Screening p) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PatientDetailScreen(
              record: p,
              onUpdated: () {
                _load();
                widget.onRecordChanged?.call();
              },
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar circle top row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: const Color(0xFFEEEEEE),
                    child: Text(
                      p.patientName.isNotEmpty ? p.patientName[0].toUpperCase() : '?',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: C.ink, fontSize: 13),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: p.level.color.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      p.level.label,
                      style: TextStyle(color: p.level.color, fontWeight: FontWeight.w800, fontSize: 10),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              // Nama Pasien (Bold placeholder representation)
              Text(
                p.patientName,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: C.ink),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              // Subtitle info: Usia & Posko
              Text(
                '${p.ageMonths ~/ 12} thn • ${p.notes.isNotEmpty ? p.notes.split('|').first.trim() : "Posko"}',
                style: const TextStyle(fontSize: 11, color: C.muted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              // Baris Suhu & Measles Score
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${p.celsius.toStringAsFixed(1)}°C',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: p.celsius >= 38 ? C.critical : C.ink,
                    ),
                  ),
                  Text(
                    'AI ${(p.koplik * 100).toInt()}%',
                    style: const TextStyle(fontSize: 10, color: C.muted, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
