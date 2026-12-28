import 'package:flutter/material.dart';

import 'dialog.dart';
import 'gaya.dart';
import 'models.dart';
import 'store.dart';

class TpPage extends StatefulWidget {
  const TpPage({super.key});

  @override
  State<TpPage> createState() => _TpPageState();
}

class _TpPageState extends State<TpPage> {
  int tingkat = 1;

  Future<void> _form([Tp? tp]) async {
    final nama = TextEditingController(text: tp?.nama ?? '');
    final baris = [
      for (final a in tp?.aspek ?? <Aspek>[])
        (id: a.id, c: TextEditingController(text: a.nama))
    ];
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (d) => StatefulBuilder(
        builder: (d, segarkan) => AlertDialog(
          title: Text(tp == null ? 'Tambah TP' : 'Edit TP'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(children: [
                TextField(
                  controller: nama,
                  minLines: 1,
                  maxLines: 3,
                  decoration:
                      const InputDecoration(labelText: 'Tujuan Pembelajaran'),
                ),
                for (final b in baris)
                  Padding(
                    key: ValueKey(b.id),
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(children: [
                      Expanded(
                        child: TextField(
                          controller: b.c,
                          decoration:
                              const InputDecoration(labelText: 'Aspek'),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => segarkan(() => baris.remove(b)),
                      ),
                    ]),
                  ),
                TextButton.icon(
                  onPressed: () => segarkan(() =>
                      baris.add((id: idBaru(), c: TextEditingController()))),
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah aspek'),
                ),
              ]),
            ),
          ),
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
    final aspek = [
      for (final b in baris)
        if (b.c.text.trim().isNotEmpty) Aspek(b.id, b.c.text.trim())
    ];
    if (tp == null) {
      final baru = Tp(idBaru(), tingkat, nama.text.trim(), aspek,
          mapel: store.mapel);
      store.periode.tp.add(baru);
      store.tpId = baru.id;
    } else {
      tp.nama = nama.text.trim();
      tp.aspek = aspek;
    }
    store.simpan();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final daftar = store.periode.tpTingkat(tingkat, store.mapel).reversed.toList();
    return Scaffold(
      appBar: AppBar(title: const Text('TP dan aspek')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _form,
        icon: const Icon(Icons.add),
        label: const Text('Tambah TP'),
      ),
      body: ListView(padding: const EdgeInsets.only(bottom: 90), children: [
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
          padding: const EdgeInsets.all(12),
          child: Wrap(spacing: 8, children: [
            for (var i = 1; i <= 6; i++)
              ChoiceChip(
                label: Text('Kelas $i'),
                selected: tingkat == i,
                onSelected: (_) => setState(() => tingkat = i),
              ),
          ]),
        ),
        for (final t in daftar)
          Timbul(
              child: ListTile(
            title: Text(t.nama),
            subtitle: Text(t.aspek.isEmpty
                ? 'Tanpa aspek'
                : t.aspek.map((a) => a.nama).join(', ')),
            onTap: () => _form(t),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await yakin(context, 'Hapus TP?',
                    'Semua nilai pada TP ini ikut terhapus.')) {
                  store.hapusTp(t);
                  setState(() {});
                }
              },
            ),
          )),
      ]),
    );
  }
}
