import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'dialog.dart';
import 'ekspor.dart';
import 'models.dart';
import 'store.dart';

class EksporPage extends StatefulWidget {
  const EksporPage({super.key});

  @override
  State<EksporPage> createState() => _EksporPageState();
}

class _EksporPageState extends State<EksporPage> {
  String? kelasId;
  bool pakaiRekap = true, pakaiKet = true, pakaiRinci = false, pakaiSemua = false;

  List<Tabel> _tabel(Kelas k) {
    final p = store.periode;
    return [
      if (pakaiRekap) rekap(p, k, store.mapel),
      if (pakaiKet) keterangan(p, k, store.mapel),
      if (pakaiRinci) rincian(p, k, store.mapel),
      if (pakaiSemua) rekapSemua(p, k),
    ];
  }

  Future<void> _salin(Kelas k) async {
    await Clipboard.setData(ClipboardData(text: keTsv(_tabel(k))));
    if (mounted) info(context, 'Tersalin. Tempel di sel A1 Google Sheets.');
  }

  Future<void> _csv(Kelas k) async {
    // \uFEFF agar karakter non-ASCII terbaca benar di spreadsheet
    final data =
        Uint8List.fromList(utf8.encode('\uFEFF${keCsv(_tabel(k))}'));
    final nama = 'nilai-${store.mapel}-${k.nama}-${store.periode.label}'
        .replaceAll(RegExp(r'[^A-Za-z0-9-]+'), '_');
    await SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(data, mimeType: 'text/csv')],
      fileNameOverrides: ['$nama.csv'],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final daftar = store.periode.kelas;
    if (daftar.isEmpty) {
      return const Center(child: Text('Belum ada kelas.'));
    }
    final k = daftar.firstWhere((x) => x.id == kelasId,
        orElse: () => daftar.first);
    final kosong = !pakaiRekap && !pakaiKet && !pakaiRinci && !pakaiSemua;
    return ListView(padding: const EdgeInsets.all(16), children: [
      DropdownButton<String>(
        isExpanded: true,
        value: k.id,
        items: [
          for (final x in daftar)
            DropdownMenuItem(value: x.id, child: Text(x.nama)),
        ],
        onChanged: (v) => setState(() => kelasId = v),
      ),
      DropdownButton<String>(
        isExpanded: true,
        value: store.mapel,
        items: [
          for (final m in daftarMapel)
            DropdownMenuItem(value: m, child: Text(m)),
        ],
        onChanged: (v) => setState(() {
          store.mapel = v!;
          store.tpId = null;
        }),
      ),
      CheckboxListTile(
        title: const Text('Rekap nilai'),
        value: pakaiRekap,
        onChanged: (v) => setState(() => pakaiRekap = v!),
      ),
      CheckboxListTile(
        title: const Text('Keterangan TP (di bawah)'),
        value: pakaiKet,
        onChanged: (v) => setState(() => pakaiKet = v!),
      ),
      CheckboxListTile(
        title: const Text('Rincian per aspek (tabel terpisah)'),
        value: pakaiRinci,
        onChanged: (v) => setState(() => pakaiRinci = v!),
      ),
      CheckboxListTile(
        title: const Text('Nilai akhir semua mapel'),
        value: pakaiSemua,
        onChanged: (v) => setState(() => pakaiSemua = v!),
      ),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: kosong ? null : () => _salin(k),
        icon: const Icon(Icons.copy),
        label: const Text('Salin'),
      ),
      OutlinedButton.icon(
        onPressed: kosong ? null : () => _csv(k),
        icon: const Icon(Icons.table_view),
        label: const Text('Ekspor CSV'),
      ),
    ]);
  }
}
