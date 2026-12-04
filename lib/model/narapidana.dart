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
  String _status; // 'Aktif', 'Bebas', 'Tahanan', 'Narapidana'
  final String _blok;
  String _selNomor;
  final DateTime tanggalMasuk;
  Vonis _vonis;
  Sel? _sel;

  Narapidana({
    this.id,
    required String nik,
    required String nama,
    DateTime? tanggalLahir,
    required this.noRegistrasi,
    required String status,
    String blok = 'Blok A',
    String selNomor = 'A-01',
    required this.tanggalMasuk,
    required DateTime? estimasiBebas,
    Sel? sel,
  }) : _status = status,
       _blok = blok,
       _selNomor = selNomor,
       _vonis = Vonis.dariRentang(
         noPerkara: noRegistrasi,
         tanggalMulai: tanggalMasuk,
         tanggalBebas: estimasiBebas,
       ),
       super(nik, nama, tanggalLahir ?? DateTime(1990, 1, 1)) {
    if (estimasiBebas != null && estimasiBebas.isBefore(tanggalMasuk)) {
      throw ArgumentError('Estimasi bebas tidak boleh sebelum tanggal masuk.');
    }
    if (sel != null) sel.masukkan(this);
  }

  String get status => _status;
  String get blok => _blok;
  String get selNomor => _selNomor;
  Vonis get vonis => _vonis;
  DateTime? get estimasiBebas => _vonis.tanggalBebas();
  Sel? get sel => _sel;

  void ubahStatus(String statusBaru) {
    if (statusBaru.trim().isEmpty) {
      throw ArgumentError('Status narapidana tidak boleh kosong.');
    }
    _status = statusBaru.trim();
  }

  bool pindahSel(Sel selBaru) => selBaru.masukkan(this);

  /// Dipanggil oleh Sel saat relasi penghuni berubah.
  void perbaruiSel(Sel? sel) {
    _sel = sel;
    _selNomor = sel?.nomor ?? '';
  }

  int? sisaMasaTahanan() {
    final tanggalBebas = estimasiBebas;
    if (tanggalBebas == null) return null;

    final diff = tanggalBebas.difference(DateTime.now()).inDays;
    return diff > 0 ? diff : 0;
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
    _vonis = Vonis.dariRentang(
      noPerkara: _vonis.noPerkara,
      jenisKejahatan: _vonis.jenisKejahatan,
      tanggalMulai: _vonis.tanggalMulai,
      tanggalBebas: tanggalBaru,
    );
  }

  @override
  String info() {
    return 'Napi: ${getNama()} [Reg: $noRegistrasi] - Blok/Sel: $_blok/$_selNomor - Status: $_status';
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
      'blok': _blok,
      'sel': _selNomor,
      'tanggal_masuk': tanggalMasuk.toIso8601String().substring(0, 10),
      'estimasi_bebas': estimasiBebas?.toIso8601String().substring(0, 10),
      'status': _status,
    };
  }
}
