// file: lib/model/narapidana.dart
import 'orang.dart';
import 'sel.dart';
import 'vonis.dart';

class MasaRemisi {
  MasaRemisi({this.hari = 0, this.bulan = 0, this.tahun = 0}) {
    if (hari < 0 || bulan < 0 || tahun < 0) {
      throw ArgumentError('Komponen remisi tidak boleh bernilai negatif.');
    }
    if (hari == 0 && bulan == 0 && tahun == 0) {
      throw ArgumentError('Minimal satu komponen remisi harus lebih dari 0.');
    }
  }

  final int hari;
  final int bulan;
  final int tahun;

  String get label => [
    if (tahun > 0) '$tahun tahun',
    if (bulan > 0) '$bulan bulan',
    if (hari > 0) '$hari hari',
  ].join(' ');

  DateTime kurangiDari(DateTime tanggal) {
    final jumlahBulan = tahun * 12 + bulan;
    final tanggalSetelahBulan = jumlahBulan == 0
        ? tanggal
        : _kurangiBulan(tanggal, jumlahBulan);
    return tanggalSetelahBulan.subtract(Duration(days: hari));
  }

  DateTime _kurangiBulan(DateTime tanggal, int jumlahBulan) {
    final targetBulan = DateTime(tanggal.year, tanggal.month - jumlahBulan, 1);
    final hariTerakhir = DateTime(
      targetBulan.year,
      targetBulan.month + 1,
      0,
    ).day;

    return DateTime(
      targetBulan.year,
      targetBulan.month,
      tanggal.day.clamp(1, hariTerakhir),
    );
  }
}

/// Narapidana mewarisi identitas dasar dari kelas Orang.
class Narapidana extends Orang {
  final int? id;
  final String noRegistrasi;
  String status; // 'Aktif', 'Bebas', 'Tahanan', 'Narapidana'
  String blok;
  String selNomor;
  final DateTime tanggalMasuk;
  DateTime? estimasiBebas;
  Sel? _sel;
  final List<Vonis> _daftarVonis = [];

  Narapidana({
    this.id,
    required String nik,
    required String nama,
    DateTime? tanggalLahir,
    required this.noRegistrasi,
    required this.status,
    this.blok = 'Blok A',
    this.selNomor = 'A-01',
    required this.tanggalMasuk,
    required this.estimasiBebas,
    Sel? sel,
  }) : super(nik, nama, tanggalLahir ?? DateTime(1990, 1, 1)) {
    if (estimasiBebas != null && estimasiBebas!.isBefore(tanggalMasuk)) {
      throw ArgumentError('Estimasi bebas tidak boleh sebelum tanggal masuk.');
    }
    if (sel != null) sel.masukkan(this);
  }

  Sel? get sel => _sel;
  List<Vonis> get daftarVonis => List.unmodifiable(_daftarVonis);

  void tambahVonis(Vonis vonis) {
    _daftarVonis.add(vonis);
  }

  bool pindahSel(Sel selBaru) => selBaru.masukkan(this);

  /// Dipanggil oleh Sel saat relasi penghuni berubah.
  void perbaruiSel(Sel? sel) {
    _sel = sel;
    selNomor = sel?.nomor ?? '';
  }

  int? sisaMasaTahanan() {
    final tanggalBebas = estimasiBebas;
    if (tanggalBebas == null) return null;

    final totalHari = _daftarVonis.fold(
      0,
      (total, vonis) => total + vonis.lamaHukuman,
    );
    if (totalHari == 0) {
      final diff = tanggalBebas.difference(DateTime.now()).inDays;
      return diff > 0 ? diff : 0;
    }
    return totalHari;
  }

  String get estimasiBebasLabel {
    final tanggalBebas = estimasiBebas;
    return tanggalBebas == null
        ? 'Seumur hidup'
        : tanggalBebas.toIso8601String().substring(0, 10);
  }

  String get sisaMasaTahananLabel {
    final sisaHari = sisaMasaTahanan();
    return sisaHari == null ? 'Seumur hidup' : '$sisaHari hari';
  }

  void potongMasaTahanan(MasaRemisi remisi) {
    final tanggalBebas = estimasiBebas;
    if (tanggalBebas == null) {
      throw StateError('Remisi tanggal tidak tersedia untuk vonis seumur hidup.');
    }

    final tanggalBaru = remisi.kurangiDari(tanggalBebas);
    if (tanggalBaru.isBefore(tanggalMasuk)) {
      throw StateError('Jumlah remisi melebihi masa tahanan yang tercatat.');
    }
    estimasiBebas = tanggalBaru;
  }

  @override
  String info() {
    return 'Napi: ${getNama()} [Reg: $noRegistrasi] - Blok/Sel: $blok/$selNomor - Status: $status';
  }

  /// Konversi dari Map SQLite ke Objek Narapidana
  factory Narapidana.fromMap(Map<String, Object?> map) {
    final tglMasukStr = map['tanggal_masuk']?.toString();
    if (tglMasukStr == null || tglMasukStr.isEmpty) {
      throw const FormatException('Tanggal masuk belum tercatat.');
    }
    final tglMasuk = DateTime.parse(tglMasukStr);
    final tglBebasStr = map['estimasi_bebas']?.toString();
    final tglBebas = tglBebasStr == null || tglBebasStr.isEmpty
        ? null
        : DateTime.parse(tglBebasStr);

    return Narapidana(
      id: map['id'] as int?,
      nik: map['no_reg']?.toString() ?? '-',
      nama: map['nama']?.toString() ?? '',
      noRegistrasi: map['no_reg']?.toString() ?? '',
      status: map['status']?.toString() ?? 'Aktif',
      blok: map['blok']?.toString() ?? 'Blok A',
      selNomor: map['sel']?.toString() ?? 'A-01',
      tanggalMasuk: tglMasuk,
      estimasiBebas: tglBebas,
    );
  }

  /// Konversi dari Objek Narapidana ke Map SQLite
  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'no_reg': noRegistrasi,
      'nama': nama,
      'blok': blok,
      'sel': selNomor,
      'tanggal_masuk': tanggalMasuk.toIso8601String().substring(0, 10),
      'estimasi_bebas': estimasiBebas?.toIso8601String().substring(0, 10),
      'status': status,
    };
  }
}
