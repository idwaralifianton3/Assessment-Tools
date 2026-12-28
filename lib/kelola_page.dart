import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'dialog.dart';
import 'format_impor.dart';
import 'gaya.dart';
import 'impor.dart';
import 'models.dart';
import 'penilaian_page.dart';
import 'siswa_page.dart';
import 'store.dart';
import 'tp_page.dart';

class KelolaPage extends StatelessWidget {
  const KelolaPage({super.key});

  Widget _judul(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(t,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      );

  Future<void> _formKelas(BuildContext context, [Kelas? k]) async {
    final nama = TextEditingController(text: k?.nama ?? '');
    var tingkat = k?.tingkat ?? 1;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, segarkan) => AlertDialog(
          title: Text(k == null ? 'Tambah kelas' : 'Edit kelas'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: nama,
                decoration: const InputDecoration(labelText: 'Nama, misal 4A')),
            DropdownButton<int>(
              isExpanded: true,
              value: tingkat,
              items: [
                for (var i = 1; i <= 6; i++)
                  DropdownMenuItem(value: i, child: Text('Tingkat $i')),
              ],
              onChanged: (v) => segarkan(() => tingkat = v!),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(d), child: const Text('Batal')),
            FilledButton(
                onPressed: () => Navigator.pop(d, true),
                child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (ok != true || nama.text.trim().isEmpty) return;
    if (k == null) {
      store.periode.kelas
          .add(Kelas(idBaru(), nama.text.trim(), tingkat, <Siswa>[]));
    } else {
      k.nama = nama.text.trim();
      k.tingkat = tingkat;
    }
    store.simpan();
  }

  Future<void> _naik(BuildContext context, Kelas k) async {
    final p = store.periode;
    final adaNilai = k.siswa
        .any((s) => p.nilai.keys.any((key) => key.endsWith('|${s.id}')));
    if (adaNilai) {
      info(context,
          'Kelas ini sudah punya nilai. Buat semester baru dulu, lalu naikkan.');
      return;
    }
    final baru = k.nama.replaceFirst('${k.tingkat}', '${k.tingkat + 1}');
    if (p.kelas.any((x) => x != k && !x.lulus && x.nama == baru)) {
      info(context,
          'Kelas $baru masih ada. Naikkan atau luluskan kelas yang lebih tinggi dulu.');
      return;
    }
    if (await yakin(context, 'Naik kelas',
        '${k.nama} menjadi $baru (tingkat ${k.tingkat + 1})?')) {
      k.nama = baru;
      k.tingkat++;
      store.simpan();
    }
  }

  Future<void> _periodeBaru(BuildContext context) async {
    final tahun = TextEditingController(text: store.periode.tahun);
    var semester = store.periode.semester == 'Ganjil' ? 'Genap' : 'Ganjil';
    var salinTp = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, segarkan) => AlertDialog(
          title: const Text('Semester baru'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: tahun,
                decoration: const InputDecoration(labelText: 'Tahun ajaran')),
            DropdownButton<String>(
              isExpanded: true,
              value: semester,
              items: const [
                DropdownMenuItem(value: 'Ganjil', child: Text('Ganjil')),
                DropdownMenuItem(value: 'Genap', child: Text('Genap')),
              ],
              onChanged: (v) => segarkan(() => semester = v!),
            ),
            CheckboxListTile(
              title: const Text('Salin TP juga'),
              value: salinTp,
              onChanged: (v) => segarkan(() => salinTp = v!),
            ),
            const Text('Kelas dan siswa ikut disalin. Nilai mulai kosong.'),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(d), child: const Text('Batal')),
            FilledButton(
                onPressed: () => Navigator.pop(d, true),
                child: const Text('Buat')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final t = tahun.text.trim();
    if (store.semua.any((p) => p.tahun == t && p.semester == semester)) {
      if (context.mounted) info(context, 'Semester itu sudah ada');
      return;
    }
    store.tambahPeriode(t, semester, salinTp);
  }

  Future<void> _bobot(BuildContext context) async {
    final p = store.periode;
    final teks = await mintaTeks(
      context,
      'Bobot: TP, Tengah, Akhir (%)',
      awal: '${p.bobotTp}, ${p.bobotSts}, ${p.bobotSas}',
      petunjuk: '50, 25, 25',
    );
    if (teks == null) return;
    final v = teks.split(',').map((e) => int.tryParse(e.trim())).toList();
    if (v.length != 3 ||
        v.any((e) => e == null || e < 0) ||
        v.fold<int>(0, (a, b) => a + b!) != 100) {
      if (context.mounted) {
        info(context, 'Isi tiga angka dipisah koma, total harus 100');
      }
      return;
    }
    p.bobotTp = v[0]!;
    p.bobotSts = v[1]!;
    p.bobotSas = v[2]!;
    store.simpan();
  }

  Future<void> _predikat(BuildContext context) async {
    final p = store.periode;
    final isian = [
      for (final v in p.nilaiPredikat) TextEditingController(text: '$v')
    ];
    var ubah = false;
    String? galat;
    await showDialog<void>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, segarkan) => AlertDialog(
          title: const Text('Angka predikat'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 0; i < kategori.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(
                    controller: isian[i],
                    keyboardType: TextInputType.number,
                    inputFormatters: [BatasNilai()],
                    decoration: InputDecoration(labelText: kategori[i]),
                  ),
                ),
              CheckboxListTile(
                title: const Text('Ubah juga nilai yang sudah tercatat'),
                value: ubah,
                onChanged: (v) => segarkan(() => ubah = v!),
              ),
              if (galat != null)
                Text(galat!, style: const TextStyle(color: Colors.red)),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(d), child: const Text('Batal')),
            FilledButton(
              onPressed: () {
                final v = [for (final c in isian) int.tryParse(c.text) ?? 0];
                if (!(v[0] > v[1] && v[1] > v[2] && v[2] > v[3] && v[3] > 0)) {
                  segarkan(() => galat =
                      'Isi semua, urut dari besar ke kecil, dan tidak boleh sama');
                  return;
                }
                p.gantiPredikat(v, ubah);
                store.simpan();
                Navigator.pop(d);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _unduhFormat() async {
    await SharePlus.instance.share(ShareParams(
      files: [
        XFile.fromData(
          base64Decode(formatImporBase64),
          mimeType:
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        )
      ],
      fileNameOverrides: ['format-siswa-iat.xlsx'],
    ));
  }

  Future<void> _impor(BuildContext context) async {
    final file = await openFile();
    if (file == null) return;
    final HasilBaca h;
    try {
      h = bacaExcel(await file.readAsBytes());
    } catch (_) {
      if (context.mounted) info(context, 'File bukan Excel (.xlsx) yang benar');
      return;
    }
    if (!context.mounted) return;

    // Ada baris bermasalah: batalkan, agar tidak ada siswa yang hilang.
    if (h.masalah.isNotEmpty) {
      await showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('Perbaiki file dulu'),
          content: SingleChildScrollView(child: Text(h.masalah.join('\n'))),
          actions: [
            FilledButton(
                onPressed: () => Navigator.pop(d), child: const Text('Tutup')),
          ],
        ),
      );
      return;
    }

    final r = susun(store.periode, h.siswa);
    final ringkas = [
      for (final k in r.kelas.where((k) => !k.lulus))
        '${k.nama}: ${k.siswa.length} siswa'
    ].join('\n');
    final ya = await yakin(
      context,
      'Timpa daftar siswa ${store.periode.label}?',
      '$ringkas\n\nSiswa lama yang tidak ada di file: ${r.dihapus} '
      '(${r.dihapusBernilai} sudah punya nilai, ikut terhapus).\n'
      'Sebaiknya Backup dulu.',
    );
    if (!ya) return;
    store.timpaSiswa(r.kelas);
    if (context.mounted) info(context, 'Impor selesai: ${h.siswa.length} siswa');
  }

  Future<void> _backup() async {
    final data = Uint8List.fromList(utf8.encode(store.keJson()));
    final tgl = DateTime.now().toIso8601String().substring(0, 10);
    await SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(data, mimeType: 'application/json')],
      fileNameOverrides: ['backup-iat-$tgl.json'],
    ));
  }

  Future<void> _pulihkan(BuildContext context) async {
    final file = await openFile();
    if (file == null || !context.mounted) return;
    if (!await yakin(context, 'Pulihkan data',
        'Semua data di aplikasi akan diganti isi file ini. Lanjutkan?')) {
      return;
    }
    try {
      store.pulihkan(await file.readAsString());
      if (context.mounted) info(context, 'Data dipulihkan');
    } catch (_) {
      if (context.mounted) info(context, 'File bukan backup IAT yang benar');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = store.periode;
    return ListView(children: [
      _judul('Tahun ajaran dan semester'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: DropdownButton<String>(
          isExpanded: true,
          value: p.id,
          items: [
            for (final x in store.semua)
              DropdownMenuItem(value: x.id, child: Text(x.label)),
          ],
          onChanged: (v) => store.pilihPeriode(v!),
        ),
      ),
      Timbul(child: ListTile(
        leading: const Icon(Icons.add),
        title: const Text('Semester baru'),
        onTap: () => _periodeBaru(context),
      )),
      _judul('Kelas dan siswa'),
      for (final k in p.kelas)
        Timbul(child: ListTile(
          title: Text(k.lulus ? '${k.nama} (lulus, diarsipkan)' : k.nama),
          subtitle: Text('Tingkat ${k.tingkat}, ${k.siswa.length} siswa'),
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => SiswaPage(kelas: k))),
          trailing: PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'edit') await _formKelas(context, k);
              if (v == 'naik') await _naik(context, k);
              if (v == 'lulus' &&
                  await yakin(context, 'Luluskan ${k.nama}?',
                      'Kelas diarsipkan, data tidak dihapus.')) {
                k.lulus = true;
                store.simpan();
              }
              if (v == 'batal') {
                k.lulus = false;
                store.simpan();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit kelas')),
              if (!k.lulus && k.tingkat < 6)
                const PopupMenuItem(value: 'naik', child: Text('Naik kelas')),
              if (!k.lulus && k.tingkat == 6)
                const PopupMenuItem(value: 'lulus', child: Text('Luluskan')),
              if (k.lulus)
                const PopupMenuItem(
                    value: 'batal', child: Text('Batalkan lulus')),
            ],
          ),
        )),
      Timbul(child: ListTile(
        leading: const Icon(Icons.add),
        title: const Text('Tambah kelas'),
        onTap: () => _formKelas(context),
      )),
      Timbul(
          child: ListTile(
        leading: const Icon(Icons.download),
        title: const Text('Unduh format Excel'),
        onTap: _unduhFormat,
      )),
      Timbul(
          child: ListTile(
        leading: const Icon(Icons.upload_file),
        title: const Text('Impor siswa dari Excel'),
        subtitle: const Text('Menimpa daftar siswa semester ini'),
        onTap: () => _impor(context),
      )),
      _judul('Penilaian'),
      Timbul(child: ListTile(
        leading: const Icon(Icons.checklist),
        title: const Text('TP dan aspek'),
        onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const TpPage())),
      )),
      Timbul(child: ListTile(
        leading: const Icon(Icons.tune),
        title: const Text('Angka predikat'),
        subtitle: Text(
            p.predikat.entries.map((e) => '${e.key} ${e.value}').join(', ')),
        onTap: () => _predikat(context),
      )),
      Timbul(child: ListTile(
        leading: const Icon(Icons.percent),
        title: const Text('Bobot nilai akhir'),
        subtitle: Text(
            'TP ${p.bobotTp}%, Tengah ${p.bobotSts}%, Akhir ${p.bobotSas}%'),
        onTap: () => _bobot(context),
      )),
      _judul('Cadangan data'),
      Timbul(child: ListTile(
        leading: const Icon(Icons.save_alt),
        title: const Text('Backup (simpan ke Drive atau kirim)'),
        onTap: _backup,
      )),
      Timbul(child: ListTile(
        leading: const Icon(Icons.restore),
        title: const Text('Pulihkan dari file backup'),
        onTap: () => _pulihkan(context),
      )),
      const SizedBox(height: 24),
    ]);
  }
}
