import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

final store = Store();

class Store extends ChangeNotifier {
  static const _kunci = 'iat_data_v1';
  late SharedPreferences _prefs;
  List<Periode> semua = [];
  String aktifId = '';
  String? galatMuat;

  // Pilihan layar Penilaian (tidak disimpan permanen).
  String? kelasId;
  String mapel = 'PJOK';
  String? tpId;
  List<String>? urutanAcak;

  Periode get periode => semua.firstWhere((p) => p.id == aktifId);

  Future<void> muat() async {
    _prefs = await SharedPreferences.getInstance();
    final teks = _prefs.getString(_kunci);
    if (teks != null) {
      try {
        _baca(teks);
        return;
      } catch (e) {
        galatMuat = '$e';
      }
    }
    final now = DateTime.now();
    final awal = now.month >= 7 ? now.year : now.year - 1;
    final p = Periode(
        idBaru(), '$awal/${awal + 1}', now.month >= 7 ? 'Ganjil' : 'Genap');
    semua = [p];
    aktifId = p.id;
  }

  void _baca(String teks) {
    final j = jsonDecode(teks) as Map<String, dynamic>;
    final daftar = (j['periode'] as List)
        .map((e) => Periode.fromJson(e as Map<String, dynamic>))
        .toList();
    final aktif = j['aktif'] as String;
    if (!daftar.any((p) => p.id == aktif)) {
      throw const FormatException('Bukan data IAT yang lengkap');
    }
    semua = daftar;
    aktifId = aktif;
  }

  String keJson() => jsonEncode({
        'versi': 1,
        'aktif': aktifId,
        'periode': semua.map((p) => p.toJson()).toList(),
      });

  /// Simpan lalu segarkan tampilan.
  void simpan() {
    if (galatMuat == null) _prefs.setString(_kunci, keJson());
    notifyListeners();
  }

  void pulihkan(String teks) {
    _baca(teks); // melempar galat jika file salah; data lama tetap utuh
    galatMuat = null;
    _resetPilihan();
    simpan();
  }

  void pilihPeriode(String id) {
    aktifId = id;
    _resetPilihan();
    simpan();
  }

  void _resetPilihan() {
    kelasId = null;
    tpId = null;
    urutanAcak = null;
  }

  void tambahPeriode(String tahun, String semester, bool salinTp) {
    final lama = periode;
    final baru = Periode(idBaru(), tahun, semester)
      ..bobotTp = lama.bobotTp
      ..bobotSts = lama.bobotSts
      ..bobotSas = lama.bobotSas
      ..nilaiPredikat = [...lama.nilaiPredikat]
      ..kelas = [
        for (final k in lama.kelas)
          if (!k.lulus) Kelas.fromJson(jsonDecode(jsonEncode(k.toJson())))
      ];
    if (salinTp) {
      baru.tp = [
        for (final t in lama.tp) Tp.fromJson(jsonDecode(jsonEncode(t.toJson())))
      ];
    }
    semua.add(baru);
    pilihPeriode(baru.id);
  }

  void hapusSiswa(Kelas k, Siswa s) {
    k.siswa.remove(s);
    periode.nilai.removeWhere((key, _) => key.endsWith('|${s.id}'));
    simpan();
  }

  /// Menimpa daftar siswa semester aktif; TP dan bobot tetap.
  void timpaSiswa(List<Kelas> baru) {
    periode.kelas = baru;
    final ada = {
      for (final k in baru)
        for (final s in k.siswa) s.id
    };
    periode.nilai.removeWhere((key, _) => !ada.contains(key.split('|').last));
    kelasId = null;
    urutanAcak = null;
    simpan();
  }

  void hapusTp(Tp t) {
    periode.tp.remove(t);
    periode.nilai.removeWhere((key, _) => key.startsWith('${t.id}|'));
    tpId = null;
    simpan();
  }
}
