import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dialog.dart';
import 'gaya.dart';
import 'models.dart';
import 'store.dart';

/// Menolak angka di atas 100, angka 0, dan selain digit.
class BatasNilai extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final t = newValue.text;
    if (t.isEmpty) return newValue;
    final ok = RegExp(r'^[1-9][0-9]{0,2}$').hasMatch(t) && int.parse(t) <= 100;
    return ok ? newValue : oldValue;
  }
}

class PenilaianPage extends StatefulWidget {
  const PenilaianPage({super.key});

  @override
  State<PenilaianPage> createState() => _PenilaianPageState();
}

class _PenilaianPageState extends State<PenilaianPage> {
  final _teks = <String, TextEditingController>{};
  final _fokus = <String, FocusNode>{};

  @override
  void dispose() {
    for (final c in _teks.values) {
      c.dispose();
    }
    for (final f in _fokus.values) {
      f.dispose();
    }
    super.dispose();
  }

  Periode get p => store.periode;
  bool get ujian =>
      store.tpId!.startsWith('STS') || store.tpId!.startsWith('SAS');

  Tp? get tp {
    for (final t in p.tp) {
      if (t.id == store.tpId) return t;
    }
    return null;
  }

  String _kunci(Siswa s) => '${store.tpId}|${s.id}';

  String _isi(Siswa s) {
    final v = p.cari(store.tpId!, s.id)?.hasil(tp);
    return v == null ? '' : '${bulat(v)}';
  }

  TextEditingController _ctrl(Siswa s) => _teks.putIfAbsent(
      _kunci(s), () => TextEditingController(text: _isi(s)));

  FocusNode _node(Siswa s) => _fokus.putIfAbsent(_kunci(s), () => FocusNode());

  Nilai _catatan(Siswa s) => p.nilai.putIfAbsent(_kunci(s), () => Nilai());

  /// Mengisi aspek yang belum ada dengan Cukup.
  void _lengkapi(Nilai n) {
    for (final a in tp?.aspek ?? <Aspek>[]) {
      n.aspek.putIfAbsent(a.id, () => p.cukup);
    }
  }

  void _selesaiUbah(Siswa s) {
    _ctrl(s).text = _isi(s);
    store.simpan();
    setState(() {});
  }

  void _ketik(Siswa s, String t) {
    final n = _catatan(s);
    n.manual = int.tryParse(t);
    n.dariPredikat = false;
    // Aspek tidak diisi otomatis, supaya rincian hanya berisi yang dinilai.
    if (n.kosong) p.nilai.remove(_kunci(s));
    store.simpan();
    setState(() {});
  }

  void _pilih(Siswa s, String? aspekId, int v) {
    final n = _catatan(s)..absen = '';
    if (aspekId == null) {
      n.manual = v;
      n.dariPredikat = true;
    } else {
      _lengkapi(n);
      n.aspek[aspekId] = v;
      n.manual = null;
    }
    _selesaiUbah(s);
  }

  /// Mencatat nilai default untuk TP yang belum diisi.
  void _catatDefault(Siswa s) {
    if (ujian) return; // ujian tidak diberi nilai otomatis
    final n = _catatan(s);
    if (n.absen.isNotEmpty) return;
    _lengkapi(n);
    if (tp!.aspek.isEmpty && n.manual == null) {
      n.manual = p.cukup;
      n.dariPredikat = true;
    }
    _selesaiUbah(s);
  }

  void _absen(Siswa s, String kode) {
    final n = _catatan(s);
    n.absen = n.absen == kode ? '' : kode;
    if (n.kosong) p.nilai.remove(_kunci(s));
    _selesaiUbah(s);
  }

  Siswa? _berikut(List<Siswa> urut, Siswa s) {
    final i = urut.indexWhere((x) => x.id == s.id);
    final acak = store.urutanAcak != null;
    for (var k = 1; k < urut.length; k++) {
      final j = i + k;
      if (!acak && j >= urut.length) break;
      final calon = urut[j % urut.length];
      final n = p.cari(store.tpId!, calon.id);
      if (n != null && n.absen.isNotEmpty) continue;
      if (acak && n?.hasil(tp) != null) continue;
      return calon;
    }
    return null;
  }

  void _fokusKe(Siswa? s) {
    if (s == null) {
      FocusScope.of(context).unfocus();
      info(context, 'Sudah sampai siswa terakhir');
      return;
    }
    final f = _node(s);
    f.requestFocus();
    final c = f.context;
    if (c != null) {
      Scrollable.ensureVisible(c,
          alignment: 0.3, duration: const Duration(milliseconds: 200));
    }
  }

  void _enter(List<Siswa> urut, Siswa s) {
    if (_ctrl(s).text.isEmpty) _catatDefault(s);
    _fokusKe(_berikut(urut, s));
  }

  Future<void> _panel(List<Siswa> urut, Siswa mulai) async {
    FocusScope.of(context).unfocus();
    Siswa? s = mulai;
    while (s != null && mounted) {
      final siswa = s;
      final lanjut = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (c) => StatefulBuilder(builder: (c, segarkan) {
          final n = p.cari(store.tpId!, siswa.id);
          final v = n?.hasil(tp);
          return SizedBox(
            height: MediaQuery.of(c).size.height * 0.8,
            child: SafeArea(
              child: Column(children: [
                ListTile(
                  title: Text(siswa.nama,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  trailing: Text(
                    'Nilai: ${v == null ? '-' : bulat(v)}',
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
                Wrap(spacing: 6, children: [
                  for (final e in p.predikat.entries)
                    OutlinedButton(
                      onPressed: () {
                        final m = _catatan(siswa)
                          ..absen = ''
                          ..manual = null;
                        for (final a in tp!.aspek) {
                          m.aspek[a.id] = e.value;
                        }
                        _selesaiUbah(siswa);
                        segarkan(() {});
                      },
                      child: Text('Semua ${singkatan[e.key]}'),
                    ),
                ]),
                Expanded(
                  child: ListView(children: [
                    for (final a in tp!.aspek)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.nama),
                            Wrap(spacing: 8, children: [
                              for (final e in p.predikat.entries)
                                ChoiceChip(
                                  label: Text(singkatan[e.key]!),
                                  selected:
                                      (n?.aspek[a.id] ?? p.cukup) ==
                                          e.value,
                                  // abu-abu jika belum tercatat
                                  selectedColor: n?.aspek[a.id] == null
                                      ? Colors.grey.shade400
                                      : Colors.amber,
                                  onSelected: (_) {
                                    _pilih(siswa, a.id, e.value);
                                    segarkan(() {});
                                  },
                                ),
                            ]),
                          ],
                        ),
                      ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        _catatDefault(siswa);
                        Navigator.pop(c, true);
                      },
                      child: const Text('Simpan & Siswa Berikutnya'),
                    ),
                  ),
                ),
              ]),
            ),
          );
        }),
      );
      if (lanjut != true) return;
      s = _berikut(urut, siswa);
      if (s == null && mounted) info(context, 'Sudah sampai siswa terakhir');
    }
  }

  @override
  Widget build(BuildContext context) {
    final daftarKelas = p.kelas.where((k) => !k.lulus).toList();
    if (daftarKelas.isEmpty) {
      return const Center(
          child: Text('Belum ada kelas. Tambahkan di tab Kelola.'));
    }
    final kelas = daftarKelas.firstWhere((k) => k.id == store.kelasId,
        orElse: () => daftarKelas.first);
    store.kelasId = kelas.id;
    final daftarTp = p.tpTingkat(kelas.tingkat, store.mapel).reversed.toList();
    final pilihan = <String, String>{
      for (final t in daftarTp) t.id: t.nama,
      idUjian('STS', store.mapel): 'Tengah Semester',
      idUjian('SAS', store.mapel): 'Akhir Semester',
    };
    if (!pilihan.containsKey(store.tpId)) store.tpId = pilihan.keys.first;

    var urut = kelas.urutAbsen;
    final acak = store.urutanAcak;
    if (acak != null) {
      int posisi(Siswa s) {
        final i = acak.indexOf(s.id);
        return i < 0 ? acak.length : i;
      }

      urut.sort((a, b) => posisi(a).compareTo(posisi(b)));
    }

    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: DropdownButton<String>(
          isExpanded: true,
          value: store.mapel,
          items: [
            for (final x in daftarMapel)
              DropdownMenuItem(value: x, child: Text(x)),
          ],
          onChanged: (v) => setState(() {
            store.mapel = v!;
            store.tpId = null;
          }),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [
          DropdownButton<String>(
            value: kelas.id,
            items: [
              for (final k in daftarKelas)
                DropdownMenuItem(value: k.id, child: Text(k.nama)),
            ],
            onChanged: (v) => setState(() {
              store.kelasId = v;
              store.tpId = null;
              store.urutanAcak = null;
            }),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButton<String>(
              isExpanded: true,
              value: store.tpId,
              items: [
                for (final e in pilihan.entries)
                  DropdownMenuItem(
                      value: e.key,
                      child: Text(e.value, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => store.tpId = v),
            ),
          ),
        ]),
      ),
      SwitchListTile(
        dense: true,
        title: const Text('Mode acak'),
        value: acak != null,
        onChanged: (v) => setState(() {
          store.urutanAcak =
              v ? (kelas.siswa.map((s) => s.id).toList()..shuffle()) : null;
        }),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 300),
          child: Column(children: [
            for (final s in urut) _kartu(urut, s),
          ]),
        ),
      ),
    ]);
  }

  Widget _kartu(List<Siswa> urut, Siswa s) {
    final n = p.cari(store.tpId!, s.id);
    final tercatat = n?.hasil(tp) != null;
    final absen = n?.absen ?? '';
    final aspek = tp?.aspek ?? <Aspek>[];
    final abu = TextStyle(color: tercatat ? Colors.black : Colors.grey);

    Widget menu(String label, int? nilai, void Function(int) pilih) {
      return PopupMenuButton<int>(
        onSelected: pilih,
        itemBuilder: (_) => [
          for (final e in p.predikat.entries)
            PopupMenuItem(value: e.value, child: Text(e.key)),
        ],
        child: Chip(
          label: Text(
              '$label: ${p.namaPredikat(nilai ?? p.cukup)} ▾',
              style: abu),
        ),
      );
    }

    return Timbul(
      key: ValueKey(_kunci(s)),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Nomor(s.no),
            const SizedBox(width: 10),
            Expanded(
              child: Text(s.nama,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold)),
            ),
            SizedBox(
              width: 76,
              child: TextField(
                controller: _ctrl(s),
                focusNode: _node(s),
                enabled: absen.isEmpty,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [BatasNilai()],
                style: const TextStyle(fontSize: 20, color: Colors.black),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: absen.isNotEmpty
                      ? absen
                      : (ujian ? '-' : '${p.cukup}'),
                  hintStyle: const TextStyle(color: Colors.grey),
                ),
                onChanged: (t) => _ketik(s, t),
                onEditingComplete: () {},
                onSubmitted: (_) => _enter(urut, s),
              ),
            ),
          ]),
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (!ujian && absen.isEmpty && aspek.isEmpty)
                menu('Nilai', n?.manual, (v) => _pilih(s, null, v)),
              if (absen.isEmpty && aspek.length <= 2)
                for (final a in aspek)
                  menu(a.nama, n?.aspek[a.id], (v) => _pilih(s, a.id, v)),
              if (absen.isEmpty && aspek.length > 2)
                ActionChip(
                  label: Text('${aspek.length} aspek ▸', style: abu),
                  onPressed: () => _panel(urut, s),
                ),
              for (final kode in ['S', 'I', 'A'])
                ChoiceChip(
                  label: Text(kode),
                  selected: absen == kode,
                  onSelected: (_) => _absen(s, kode),
                ),
            ],
          ),
        ]),
      ),
    );
  }
}
