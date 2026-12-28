import 'package:flutter/material.dart';

void info(BuildContext context, String pesan) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(pesan)));
}

Future<bool> yakin(BuildContext context, String judul, String isi) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(judul),
      content: Text(isi),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal')),
        FilledButton(
            onPressed: () => Navigator.pop(c, true), child: const Text('Ya')),
      ],
    ),
  );
  return ok ?? false;
}

Future<String?> mintaTeks(BuildContext context, String judul,
    {String awal = '', int baris = 1, String? petunjuk}) async {
  final c = TextEditingController(text: awal);
  final hasil = await showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(judul),
      content: TextField(
        controller: c,
        autofocus: true,
        minLines: baris,
        maxLines: baris,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(hintText: petunjuk),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(d), child: const Text('Batal')),
        FilledButton(
            onPressed: () => Navigator.pop(d, c.text.trim()),
            child: const Text('Simpan')),
      ],
    ),
  );
  return (hasil == null || hasil.isEmpty) ? null : hasil;
}
