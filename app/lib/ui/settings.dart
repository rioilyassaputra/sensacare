import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/security.dart';
import '../main.dart';
import '../services/ble.dart';
import 'auth.dart';
import 'common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsScreen> {
  String? _officer, _server;
  ScannerState _ble = const ScannerState();
  late final StreamSubscription _sub;

  @override
  void initState() {
    super.initState();
    _load();
    _sub = App.ble.states.listen((s) { if (mounted) setState(() => _ble = s); });
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final o = await Security.officer();
    final s = await App.server();
    if (mounted) setState(() { _officer = o; _server = s; });
  }

  Future<void> _editServer() async {
    final c = TextEditingController(text: _server);
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Server Sinkronisasi'),
        content: TextField(controller: c, decoration: const InputDecoration(labelText: 'URL', hintText: 'https://api.sensacare.id')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Simpan')),
        ],
      ),
    );
    if (v != null && v.isNotEmpty) {
      await (await SharedPreferences.getInstance()).setString('server', v);
      await App.startSync();
      _load();
    }
  }

  Future<void> _logout() async {
    await App.lock();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  Future<void> _wipe() async {
    final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Hapus Semua Data?'),
            content: const Text('PIN, kunci enkripsi, dan seluruh data skrining lokal akan dihapus permanen. Tindakan ini tidak bisa dibatalkan.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
              TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus Semua', style: TextStyle(color: C.critical))),
            ],
          ),
        ) ?? false;
    if (!ok) return;
    await Security.wipe();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const RegisterScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Text('Pengaturan', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 20),
          // Petugas
          Card(child: ListTile(
            leading: const Icon(Icons.badge_outlined, color: C.primaryDark),
            title: const Text('Petugas'),
            subtitle: Text(_officer ?? '—'),
          )),
          const SizedBox(height: 12),
          // Scanner BLE
          Card(child: ListTile(
            leading: Icon(
                _ble.link == Link.connected ? Icons.bluetooth_connected_rounded : Icons.bluetooth_rounded,
                color: _ble.link == Link.connected ? C.safe : C.muted),
            title: const Text('Scanner Suhu'),
            subtitle: Text(_ble.link == Link.connected
                ? (_ble.simulated ? 'Mode simulasi' : 'Terhubung • ${_ble.last?.firmware ?? ""}')
                : 'Tidak terhubung'),
            trailing: _ble.link == Link.connected
                ? TextButton(onPressed: () => App.ble.disconnect(), child: const Text('Putus'))
                : FilledButton.tonal(
                    onPressed: () => App.ble.pair().catchError((e) { if (mounted) toast(context, 'Tidak ditemukan'); }),
                    child: const Text('Hubungkan')),
          )),
          const SizedBox(height: 12),
          // Server
          Card(child: ListTile(
            leading: const Icon(Icons.cloud_outlined, color: C.primaryDark),
            title: const Text('Server Sinkronisasi'),
            subtitle: Text(_server ?? App.defaultServer),
            trailing: IconButton(icon: const Icon(Icons.edit_outlined), onPressed: _editServer),
          )),
          const SizedBox(height: 12),
          // Force sync
          Card(child: ListTile(
            leading: const Icon(Icons.sync_rounded, color: C.primaryDark),
            title: const Text('Sinkronisasi Sekarang'),
            onTap: () async {
              final ok = await App.sync?.syncNow() ?? false;
              if (mounted) toast(context, ok ? 'Sinkronisasi berhasil' : 'Gagal sinkronisasi — cek koneksi');
            },
          )),
          const SizedBox(height: 12),
          // About / proposal
          Card(child: ListTile(
            leading: const Icon(Icons.info_outline_rounded, color: C.primaryDark),
            title: const Text('Tentang Sensacare'),
            subtitle: const Text('v1.0.0 • Universitas Boyolali × Entitas'),
            onTap: () => launchUrl(Uri.parse('https://uby.ac.id')),
          )),
          const SizedBox(height: 28),
          OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.lock_outlined),
            label: const Text('Kunci Aplikasi'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _wipe,
            icon: const Icon(Icons.delete_forever_rounded, color: C.critical),
            label: const Text('Hapus Semua Data', style: TextStyle(color: C.critical)),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), side: const BorderSide(color: C.critical)),
          ),
        ]),
      );
}
