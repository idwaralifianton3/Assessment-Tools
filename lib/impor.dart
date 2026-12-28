import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import 'models.dart';

class BarisImpor {
  BarisImpor(this.no, this.nama, this.kelas, this.tingkat);
  int no; // 0 berarti kosong di file
  String nama;
  String kelas;
  int tingkat;
}

class HasilBaca {
  final siswa = <BarisImpor>[];
  final masalah = <String>[];
}

String _rapi(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ');

/// "Kelas 1" dan "1" dianggap kelas yang sama.
String _kunciKelas(String s) =>
    _rapi(s).toLowerCase().replaceFirst(RegExp(r'^kelas\s*'), '');

String _kunciNama(String s) => _rapi(s).toLowerCase();

XmlDocument? _xml(Archive zip, String nama) {
  final f = zip.findFile(nama);
  if (f == null) return null;
  return XmlDocument.parse(utf8.decode(f.content as List<int>));
}

int _kolom(String ref) {
  var n = 0;
  for (final c in ref.codeUnits) {
    if (c < 65 || c > 90) break;
    n = n * 26 + (c - 64);
  }
  return n - 1;
}

/// Isi sheet pertama: nomor baris -> (nomor kolom -> teks).
Map<int, Map<int, String>> _sheetPertama(List<int> bytes) {
  final zip = ZipDecoder().decodeBytes(bytes);

  final bersama = <String>[
    for (final si in _xml(zip, 'xl/sharedStrings.xml')?.findAllElements('si') ??
        const <XmlElement>[])
      si.findAllElements('t').map((t) => t.innerText).join()
  ];

  var jalur = 'xl/worksheets/sheet1.xml';
  final sheet = _xml(zip, 'xl/workbook.xml')?.findAllElements('sheet');
  final rels = _xml(zip, 'xl/_rels/workbook.xml.rels');
  if (sheet != null && sheet.isNotEmpty && rels != null) {
    final id = sheet.first.getAttribute('r:id');
    for (final r in rels.findAllElements('Relationship')) {
      if (r.getAttribute('Id') == id) {
        final t = r.getAttribute('Target')!;
        jalur = t.startsWith('/') ? t.substring(1) : 'xl/$t';
      }
    }
  }

  final doc = _xml(zip, jalur);
  if (doc == null) throw const FormatException('Sheet tidak ditemukan');

  final hasil = <int, Map<int, String>>{};
  var urutBaris = 0;
  for (final row in doc.findAllElements('row')) {
    urutBaris = int.tryParse(row.getAttribute('r') ?? '') ?? urutBaris + 1;
    final sel = <int, String>{};
    var urutKolom = -1;
    for (final c in row.findElements('c')) {
      final ref = c.getAttribute('r');
      urutKolom = ref == null ? urutKolom + 1 : _kolom(ref);
      final jenis = c.getAttribute('t');
      final v = c.findElements('v').map((e) => e.innerText).join();
      String teks;
      if (jenis == 's') {
        final i = int.tryParse(v);
        teks = i == null || i >= bersama.length ? '' : bersama[i];
      } else if (jenis == 'inlineStr') {
        teks = c.findAllElements('t').map((e) => e.innerText).join();
      } else {
        teks = v;
      }
      if (teks.trim().isNotEmpty) sel[urutKolom] = _rapi(teks);
    }
    if (sel.isNotEmpty) hasil[urutBaris] = sel;
  }
  return hasil;
}

HasilBaca bacaExcel(List<int> bytes) {
  final baris = _sheetPertama(bytes);
  final h = HasilBaca();
  int? judul;
  var kNo = -1, kNama = -1, kKelas = -1;
  for (final e in baris.entries) {
    final nama = {for (final s in e.value.entries) s.value.toLowerCase(): s.key};
    if (nama.containsKey('nama') && nama.containsKey('kelas')) {
      judul = e.key;
      kNama = nama['nama']!;
      kKelas = nama['kelas']!;
      kNo = nama['no'] ?? -1;
      break;
    }
  }
  if (judul == null) {
    h.masalah.add('Judul kolom "Nama" dan "Kelas" tidak ditemukan.');
    return h;
  }

  final sudah = <String>{};
  for (final e in baris.entries) {
    if (e.key <= judul) continue;
    final nama = e.value[kNama] ?? '';
    final kelas = e.value[kKelas] ?? '';
    final noTeks = e.value[kNo] ?? '';
    if (nama.isEmpty && kelas.isEmpty) continue;
    final tingkat =
        int.tryParse(RegExp(r'\d+').firstMatch(kelas)?.group(0) ?? '');
    final angka = double.tryParse(noTeks);
    final noSah = noTeks.isEmpty ||
        (angka != null && angka >= 1 && angka == angka.roundToDouble());
    if (nama.isEmpty) {
      h.masalah.add('Baris ${e.key}: nama kosong');
    } else if (tingkat == null || tingkat < 1 || tingkat > 6) {
      h.masalah.add('Baris ${e.key}: kelas "$kelas" tidak dikenali');
    } else if (!noSah) {
      h.masalah.add('Baris ${e.key}: nomor "$noTeks" tidak sah');
    } else {
      final no = angka?.toInt() ?? 0;
      // Baris yang persis sama hanya dipakai sekali.
      if (sudah.add('${_kunciKelas(kelas)}|${_kunciNama(nama)}|$no')) {
        h.siswa.add(BarisImpor(no, nama, kelas, tingkat));
      }
    }
  }
  if (h.siswa.isEmpty && h.masalah.isEmpty) {
    h.masalah.add('Tidak ada data siswa di file.');
  }
  return h;
}

class Rencana {
  Rencana(this.kelas, this.dihapus, this.dihapusBernilai);
  final List<Kelas> kelas; // susunan baru, termasuk arsip lulus
  final int dihapus;
  final int dihapusBernilai;
}

/// Menyusun daftar baru tanpa mengubah data. Siswa dengan nama sama
/// mempertahankan id-nya, sehingga nilainya tidak hilang.
Rencana susun(Periode p, List<BarisImpor> data) {
  final aktif = p.kelas.where((k) => !k.lulus).toList();
  final sisa = <Siswa>[for (final k in aktif) ...k.siswa];
  final asal = <String, String>{
    for (final k in aktif)
      for (final s in k.siswa) s.id: _kunciKelas(k.nama)
  };

  final grup = <String, List<BarisImpor>>{};
  for (final b in data) {
    grup.putIfAbsent(_kunciKelas(b.kelas), () => []).add(b);
  }

  // Tahap 1: cocokkan di kelas yang sama. Tahap 2: siswa pindah kelas.
  final cocok = <BarisImpor, Siswa>{};
  for (final samaKelas in [true, false]) {
    for (final g in grup.entries) {
      for (final b in g.value) {
        if (cocok.containsKey(b)) continue;
        final calon = sisa
            .where((s) =>
                _kunciNama(s.nama) == _kunciNama(b.nama) &&
                (!samaKelas || asal[s.id] == g.key))
            .toList();
        if (calon.isEmpty || (!samaKelas && calon.length > 1)) continue;
        final s = calon.firstWhere((x) => x.no == b.no,
            orElse: () => calon.first);
        cocok[b] = s;
        sisa.remove(s);
      }
    }
  }

  final baru = <Kelas>[];
  final kunci = grup.keys.toList()..sort();
  for (final key in kunci) {
    final isi = grup[key]!;
    final lama = aktif.where((k) => _kunciKelas(k.nama) == key);
    final k = Kelas(
      lama.isEmpty ? idBaru() : lama.first.id,
      lama.isEmpty ? isi.first.kelas : lama.first.nama,
      lama.isEmpty ? isi.first.tingkat : lama.first.tingkat,
      <Siswa>[],
    );
    for (final b in isi) {
      // Nomor kosong di file: pertahankan nomor lama.
      final no = b.no != 0 ? b.no : (cocok[b]?.no ?? 0);
      k.siswa.add(Siswa(cocok[b]?.id ?? idBaru(), b.nama, no));
    }
    k.isiNomorKosong();
    baru.add(k);
  }

  final bernilai = sisa
      .where((s) => p.nilai.keys.any((n) => n.endsWith('|${s.id}')))
      .length;
  return Rencana(
      [...baru, ...p.kelas.where((k) => k.lulus)], sisa.length, bernilai);
}
