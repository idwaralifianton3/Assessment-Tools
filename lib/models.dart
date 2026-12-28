const kategori = ['Sangat Baik', 'Baik', 'Cukup', 'Kurang'];
const nilaiBawaan = [95, 83, 76, 62];
const singkatan = <String, String>{
  'Sangat Baik': 'SB',
  'Baik': 'B',
  'Cukup': 'C',
  'Kurang': 'K',
};
const daftarMapel = [
  'PJOK',
  'AL ISLAM',
  'MATEMATIKA',
  'PPKN',
  'B.INGGRIS',
  'B.ARAB',
  'PKM',
  'B.INDONESIA',
  'B.JAWA',
  'IPAS',
];

/// PJOK memakai kunci lama ('STS'/'SAS') agar data v1.1 tetap terbaca.
String idUjian(String jenis, String mapel) =>
    mapel == 'PJOK' ? jenis : '$jenis:$mapel';

int _urut = 0;
String idBaru() => '${DateTime.now().microsecondsSinceEpoch}-${_urut++}';

/// Dibulatkan hanya saat ditampilkan.
int bulat(double v) => (v + 1e-9).round();

List<T> _daftar<T>(dynamic j, T Function(Map<String, dynamic>) f) =>
    (j as List).map((e) => f(e as Map<String, dynamic>)).toList();

class Siswa {
  Siswa(this.id, this.nama, this.no);
  String id;
  String nama;
  int no; // nomor absen; 0 berarti belum ada
  Map<String, dynamic> toJson() => {'id': id, 'nama': nama, 'no': no};
  static Siswa fromJson(Map<String, dynamic> j) =>
      Siswa(j['id'], j['nama'], j['no'] ?? 0);
}

class Kelas {
  Kelas(this.id, this.nama, this.tingkat, this.siswa, {this.lulus = false});
  String id;
  String nama;
  int tingkat;
  List<Siswa> siswa;
  bool lulus;

  List<Siswa> get urutAbsen => [...siswa]..sort((a, b) => a.no.compareTo(b.no));

  int get nomorBerikut =>
      siswa.fold<int>(0, (m, s) => s.no > m ? s.no : m) + 1;

  /// Data lama belum punya nomor absen: diisi sesuai urutan tersimpan.
  void isiNomorKosong() {
    for (final s in siswa) {
      if (s.no == 0) s.no = nomorBerikut;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'tingkat': tingkat,
        'lulus': lulus,
        'siswa': siswa.map((s) => s.toJson()).toList(),
      };
  static Kelas fromJson(Map<String, dynamic> j) => Kelas(
        j['id'],
        j['nama'],
        j['tingkat'],
        _daftar(j['siswa'], Siswa.fromJson),
        lulus: j['lulus'] ?? false,
      )..isiNomorKosong();
}

class Aspek {
  Aspek(this.id, this.nama);
  String id;
  String nama;
  Map<String, dynamic> toJson() => {'id': id, 'nama': nama};
  static Aspek fromJson(Map<String, dynamic> j) => Aspek(j['id'], j['nama']);
}

class Tp {
  Tp(this.id, this.tingkat, this.nama, this.aspek, {this.mapel = 'PJOK'});
  String id;
  String mapel;
  int tingkat;
  String nama;
  List<Aspek> aspek;
  Map<String, dynamic> toJson() => {
        'id': id,
        'tingkat': tingkat,
        'mapel': mapel,
        'nama': nama,
        'aspek': aspek.map((a) => a.toJson()).toList(),
      };
  static Tp fromJson(Map<String, dynamic> j) => Tp(
        j['id'],
        j['tingkat'],
        j['nama'],
        _daftar(j['aspek'], Aspek.fromJson),
        mapel: j['mapel'] ?? 'PJOK',
      );
}

class Nilai {
  Map<String, int> aspek = {};
  int? manual;
  String absen = ''; // '', 'S', 'I', 'A'
  bool dariPredikat = false; // manual berasal dari pilihan predikat

  bool get kosong => aspek.isEmpty && manual == null && absen.isEmpty;

  /// null berarti belum ada nilai (bukan 0).
  double? hasil(Tp? tp) {
    if (absen.isNotEmpty) return null;
    if (manual != null) return manual!.toDouble();
    if (tp == null) return null;
    final v = [
      for (final a in tp.aspek)
        if (aspek[a.id] != null) aspek[a.id]!
    ];
    if (v.isEmpty) return null;
    return v.reduce((a, b) => a + b) / v.length;
  }

  Map<String, dynamic> toJson() => {
        'aspek': aspek,
        'manual': manual,
        'absen': absen,
        'dariPredikat': dariPredikat,
      };
  static Nilai fromJson(Map<String, dynamic> j) => Nilai()
    ..aspek = Map<String, int>.from(j['aspek'])
    ..manual = j['manual']
    ..absen = j['absen'] ?? ''
    ..dariPredikat = j['dariPredikat'] ?? false;
}

class Periode {
  Periode(this.id, this.tahun, this.semester);
  String id;
  String tahun;
  String semester;
  List<Kelas> kelas = [];
  List<Tp> tp = []; // urutan dibuat: paling lama di depan
  Map<String, Nilai> nilai = {};
  int bobotTp = 50, bobotSts = 25, bobotSas = 25;

  List<int> nilaiPredikat = [...nilaiBawaan];

  String get label => '$tahun - $semester';

  Map<String, int> get predikat =>
      Map.fromIterables(kategori, nilaiPredikat);

  int get cukup => nilaiPredikat[2];

  String namaPredikat(int v) {
    final i = nilaiPredikat.indexOf(v);
    return i < 0 ? '$v' : kategori[i];
  }

  /// Jika ubahTercatat, nilai dari predikat ikut disesuaikan.
  void gantiPredikat(List<int> baru, bool ubahTercatat) {
    if (ubahTercatat) {
      final peta = Map<int, int>.fromIterables(nilaiPredikat, baru);
      for (final n in nilai.values) {
        n.aspek = n.aspek.map((k, v) => MapEntry(k, peta[v] ?? v));
        if (n.dariPredikat && n.manual != null) {
          n.manual = peta[n.manual] ?? n.manual;
        }
      }
    }
    nilaiPredikat = [...baru];
  }

  List<Tp> tpTingkat(int tingkat, String mapel) =>
      tp.where((t) => t.tingkat == tingkat && t.mapel == mapel).toList();

  Nilai? cari(String tpId, String siswaId) => nilai['$tpId|$siswaId'];

  Map<String, dynamic> toJson() => {
        'id': id,
        'tahun': tahun,
        'semester': semester,
        'kelas': kelas.map((k) => k.toJson()).toList(),
        'tp': tp.map((t) => t.toJson()).toList(),
        'nilai': nilai.map((k, v) => MapEntry(k, v.toJson())),
        'bobot': [bobotTp, bobotSts, bobotSas],
        'predikat': nilaiPredikat,
      };

  static Periode fromJson(Map<String, dynamic> j) {
    final p = Periode(j['id'], j['tahun'], j['semester']);
    p.kelas = _daftar(j['kelas'], Kelas.fromJson);
    p.tp = _daftar(j['tp'], Tp.fromJson);
    p.nilai = (j['nilai'] as Map<String, dynamic>).map(
        (k, v) => MapEntry(k, Nilai.fromJson(v as Map<String, dynamic>)));
    p.bobotTp = j['bobot'][0];
    p.bobotSts = j['bobot'][1];
    p.bobotSas = j['bobot'][2];
    // Data dari v1.0 belum punya pengaturan ini.
    p.nilaiPredikat = List<int>.from(j['predikat'] ?? nilaiBawaan);
    return p;
  }
}
