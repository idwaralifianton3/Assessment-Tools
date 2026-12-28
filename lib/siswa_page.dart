import 'package:flutter/material.dart';

import 'dialog.dart';
import 'gaya.dart';
import 'models.dart';
import 'store.dart';

class SiswaPage extends StatelessWidget {
  const SiswaPage({super.key, required this.kelas});
  final Kelas kelas;

  Future<void> _tambah(BuildContext context) async {
    final teks = await mintaTeks(context, 'Tambah siswa',
        baris: 8, petunjuk: 'Satu nama per baris. Boleh tempel dari Sheets.');
    if (teks == null) return;
    for (final baris in teks.split('\n')) {
      // Boleh "Nama" saja, atau "nomor<tab>Nama" hasil salin dari Sheets.
      final cocok = RegExp(r'^\s*(\d+)[\t.)]\s*(.+)$').firstMatch(baris);
      final nama =
          (cocok?.group(2) ?? baris).replaceAll('\t', ' ').trim();
      final no = int.tryParse(cocok?.group(1) ?? '') ?? kelas.nomorBerikut;
      if (nama.isNotEmpty) kelas.siswa.add(Siswa(idBaru(), nama, no));
    }
    store.urutanAcak = null;
    store.simpan();
  }

  Future<void> _edit(BuildContext context, Siswa s) async {
    final no = TextEditingController(text: '${s.no}');
    final nama = TextEditingController(text: s.nama);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Edit siswa'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: no,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Nomor absen'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: nama,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nama'),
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
    );
    if (ok != true) return;
    final angka = int.tryParse(no.text.trim());
    if (angka == null || angka < 1 || nama.text.trim().isEmpty) {
      if (context.mounted) info(context, 'Isi nomor absen dan nama');
      return;
    }
    if (kelas.siswa.any((x) => x != s && x.no == angka) && context.mounted) {
      info(context, 'Perhatian: nomor $angka dipakai lebih dari satu siswa');
    }
    s.no = angka;
    s.nama = nama.text.trim();
    store.simpan();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text('Siswa ${kelas.nama}')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _tambah(context),
          icon: const Icon(Icons.person_add),
          label: const Text('Tambah siswa'),
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 90),
          children: [
            for (final s in kelas.urutAbsen)
              Timbul(
                key: ValueKey(s.id),
                child: ListTile(
                  leading: Nomor(s.no),
                  title: Text(s.nama),
                  onTap: () => _edit(context, s),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      if (await yakin(context, 'Hapus ${s.nama}?',
                          'Nilainya di semester ini ikut terhapus.')) {
                        store.hapusSiswa(kelas, s);
                      }
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
