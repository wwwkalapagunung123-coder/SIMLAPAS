// file: lib/model/kunjungan.dart

/// Class Kunjungan merepresentasikan sesi kunjungan warga binaan ke Lapas.
class Kunjungan {
  final int? id;
  final String _namaPengunjung;
  final String _hubungan;
  final String _noRegNarapidana;
  final String _namaNarapidana;
  String _waktu;
  String _status; // 'Terjadwal', 'Berlangsung', 'Selesai'

  Kunjungan({
    this.id,
    required String namaPengunjung,
    required String hubungan,
    required String noRegNarapidana,
    required String namaNarapidana,
    required String waktu,
    String status = 'Terjadwal',
  }) : _namaPengunjung = namaPengunjung,
       _hubungan = hubungan,
       _noRegNarapidana = noRegNarapidana,
       _namaNarapidana = namaNarapidana,
       _waktu = waktu,
       _status = status;

  String get namaPengunjung => _namaPengunjung;
  String get hubungan => _hubungan;
  String get noRegNarapidana => _noRegNarapidana;
  String get namaNarapidana => _namaNarapidana;
  String get waktu => _waktu;
  String get status => _status;

  bool jadwalkan(String waktuBaru) {
    if (waktuBaru.trim().isEmpty) return false;
    _waktu = waktuBaru.trim();
    return true;
  }

  void selesaikan() {
    _status = 'Selesai';
  }

  void mulai() {
    _status = 'Berlangsung';
  }

  String info() =>
      'Kunjungan: $namaPengunjung ($hubungan) menjenguk $namaNarapidana [$status] pada $waktu';

  factory Kunjungan.fromMap(Map<String, Object?> map) {
    return Kunjungan(
      id: map['id'] as int?,
      namaPengunjung: map['nama_pengunjung']?.toString() ?? '',
      hubungan: map['hubungan']?.toString() ?? '',
      noRegNarapidana: map['no_reg_napi']?.toString() ?? '',
      namaNarapidana: map['nama_napi']?.toString() ?? '',
      waktu: map['waktu']?.toString() ?? '',
      status: map['status']?.toString() ?? 'Terjadwal',
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'nama_pengunjung': _namaPengunjung,
      'hubungan': _hubungan,
      'no_reg_napi': _noRegNarapidana,
      'nama_napi': _namaNarapidana,
      'waktu': _waktu,
      'status': _status,
    };
  }
}
