import 'models.dart';

typedef Tabel = List<List<String>>;

String _angka(double? v) => v == null ? '' : '${bulat(v)}';

String _sel(Periode p, Tp? tp, String tpId, Siswa s) {
  final n = p.cari(tpId, s.id);
  if (n == null) return '';
  return n.absen.isNotEmpty ? n.absen : _angka(n.hasil(tp));
}

class Hasil {
  Hasil(this.nilaiTp, this.rata, this.akhir);
  final List<double?> nilaiTp;
  final double? rata;
  final String akhir;
}

Hasil hitung(Periode p, Kelas k, String mapel, Siswa s) {
  final tps = p.tpTingkat(k.tingkat, mapel);
  final nilaiTp = [for (final tp in tps) p.cari(tp.id, s.id)?.hasil(tp)];
  final ada = nilaiTp.whereType<double>().toList();
  final rata = ada.isEmpty ? null : ada.reduce((a, b) => a + b) / ada.length;
  final sts = p.cari(idUjian('STS', mapel), s.id)?.hasil(null);
  final sas = p.cari(idUjian('SAS', mapel), s.id)?.hasil(null);
  final lengkap =
      (p.bobotTp == 0 || (tps.isNotEmpty && ada.length == tps.length)) &&
          (p.bobotSts == 0 || sts != null) &&
          (p.bobotSas == 0 || sas != null);
  final akhir = lengkap
      ? _angka(((rata ?? 0) * p.bobotTp +
              (sts ?? 0) * p.bobotSts +
              (sas ?? 0) * p.bobotSas) /
          100)
      : 'Belum lengkap';
  return Hasil(nilaiTp, rata, akhir);
}

Tabel rekap(Periode p, Kelas k, String mapel) {
  final tps = p.tpTingkat(k.tingkat, mapel);
  final t = <List<String>>[
    ['Rekap $mapel - ${k.nama} - ${p.label}'],
    [
      'No',
      'Nama',
      for (var i = 0; i < tps.length; i++) 'TP${i + 1}',
      'Rata TP',
      'Tengah Semester',
      'Akhir Semester',
      'Nilai Akhir',
    ]
  ];
  for (final s in k.urutAbsen) {
    final h = hitung(p, k, mapel, s);
    t.add([
      '${s.no}',
      s.nama,
      for (final tp in tps) _sel(p, tp, tp.id, s),
      _angka(h.rata),
      _sel(p, null, idUjian('STS', mapel), s),
      _sel(p, null, idUjian('SAS', mapel), s),
      h.akhir,
    ]);
  }
  return t;
}

/// Nilai akhir semua mapel; mapel yang sama sekali belum diisi dikosongkan.
Tabel rekapSemua(Periode p, Kelas k) {
  bool terisi(String mapel, Siswa s) => [
        for (final tp in p.tpTingkat(k.tingkat, mapel)) tp.id,
        idUjian('STS', mapel),
        idUjian('SAS', mapel),
      ].any((id) => p.cari(id, s.id) != null);

  return [
    ['Nilai Akhir Semua Mapel - ${k.nama} - ${p.label}'],
    ['No', 'Nama', ...daftarMapel],
    for (final s in k.urutAbsen)
      [
        '${s.no}',
        s.nama,
        for (final m in daftarMapel)
          terisi(m, s) ? hitung(p, k, m, s).akhir : '',
      ],
  ];
}

Tabel keterangan(Periode p, Kelas k, String mapel) {
  final tps = p.tpTingkat(k.tingkat, mapel);
  return [
    ['Keterangan TP $mapel'],
    for (var i = 0; i < tps.length; i++) ['TP${i + 1}', tps[i].nama],
  ];
}

Tabel rincian(Periode p, Kelas k, String mapel) {
  final siswa = k.urutAbsen;
  final tps = p.tpTingkat(k.tingkat, mapel);
  return [
    [
      'No',
      'Nama',
      for (var i = 0; i < tps.length; i++) ...[
        for (final a in tps[i].aspek) 'TP${i + 1} - ${a.nama}',
        'TP${i + 1} Nilai',
      ],
    ],
    for (var j = 0; j < siswa.length; j++)
      [
        '${siswa[j].no}',
        siswa[j].nama,
        for (final tp in tps) ...[
          for (final a in tp.aspek)
            p.cari(tp.id, siswa[j].id)?.absen.isNotEmpty ?? false
                ? ''
                : '${p.cari(tp.id, siswa[j].id)?.aspek[a.id] ?? ''}',
          _sel(p, tp, tp.id, siswa[j]),
        ],
      ],
  ];
}

/// Cegah teks dibaca sebagai rumus, dan hilangkan tab atau baris baru.
String _aman(String s) {
  final t = s.replaceAll(RegExp(r'[\t\r\n]+'), ' ');
  return RegExp(r'^[=+\-@]').hasMatch(t) ? "'$t" : t;
}

String keTsv(List<Tabel> daftar) => daftar
    .map((t) => t.map((b) => b.map(_aman).join('\t')).join('\n'))
    .join('\n\n');

String keCsv(List<Tabel> daftar) => daftar
    .map((t) => t
        .map((b) =>
            b.map((s) => '"${_aman(s).replaceAll('"', '""')}"').join(','))
        .join('\r\n'))
    .join('\r\n\r\n');
