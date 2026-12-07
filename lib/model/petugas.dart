// file: lib/model/petugas.dart
import 'dart:developer' as developer;

import 'orang.dart';
import 'sipir.dart';
import 'kepala_sipir.dart';

/// Abstract Class Petugas mewarisi (Inheritance) kelas Orang.
/// Memenuhi pilar Inheritance dan Abstraction.
abstract class Petugas extends Orang {
  final int? id;
  final String _nip;
  final String _jabatan;
  final double _gaji;
  String? shift;
  String _blokJaga;
  String? _selJaga;
  String statusTugas;

  Petugas({
    this.id,
    required String nip,
    required String nama,
    required this._jabatan,
    this._gaji = 0.0,
    this.shift,
    this._blokJaga = '-',
    this._selJaga,
    this.statusTugas = 'Tidak Bertugas',
    String? nik,
    DateTime? tanggalLahir,
  }) : _nip = nip,
       super(nik ?? nip, nama, tanggalLahir);

  String get nip => _nip;
  String get jabatan => _jabatan;
  double get gaji => _gaji;
  String get blokJaga => _blokJaga;
  String? get selJaga => _selJaga;
  bool get isAdministrasi => jabatan == 'Administrasi';

  String getNip() => _nip;

  @override
  String info() => 'Petugas: $nama (NIP: $_nip) - Jabatan: $_jabatan';

  bool get isBertugas => _blokJaga.trim().isNotEmpty && _blokJaga.trim() != '-';

  String get labelPenugasan {
    if (!isBertugas) return '-';
    if (_selJaga != null && _selJaga!.trim().isNotEmpty) {
      return '$_blokJaga / $_selJaga';
    }
    return _blokJaga;
  }

  void aturPenugasan({String? blok, String? sel}) {
    if (blok == null || blok.trim().isEmpty || blok.trim() == '-') {
      _blokJaga = '-';
      _selJaga = null;
      statusTugas = 'Tidak Bertugas';
      return;
    }

    _blokJaga = blok.trim();
    _selJaga = (sel != null && sel.trim().isNotEmpty) ? sel.trim() : null;
    statusTugas = 'Bertugas';
  }

  /// Method polimorfis yang WAJIB diimplementasikan oleh subclass (Sipir & KepalaLapas)
  void lakukanTugas();

  /// Deskripsi tugas spesifik sesuai peran
  String getDeskripsiTugas();

  /// Factory pattern untuk membuat instance konkret (Sipir / KepalaLapas) dari data SQLite Map
  factory Petugas.fromMap(Map<String, Object?> map) {
    String requiredValue(String key) {
      final value = map[key]?.toString();
      if (value == null || value.trim().isEmpty) {
        throw FormatException('Kolom $key wajib tersedia pada data petugas.');
      }
      return value;
    }

    final role = requiredValue('role');
    final id = map['id'] as int?;
    final nip = requiredValue('nip');
    final nama = requiredValue('nama');
    final blok = map['blok']?.toString() ?? '-';

    String blokJaga = '-';
    String? selJaga;
    if (blok.contains(' / ')) {
      final parts = blok.split(' / ');
      blokJaga = parts[0].trim();
      selJaga = parts[1].trim();
    } else if (blok.isNotEmpty && blok != 'Tidak Bertugas') {
      blokJaga = blok.trim();
    }

    final statusTugas = (blokJaga != '-' && blokJaga.isNotEmpty)
        ? 'Bertugas'
        : 'Tidak Bertugas';

    if (role == 'Administrasi') {
      return Administrasi(id: id, nip: nip, nama: nama);
    }

    if (role == 'Kepala Lapas') {
      return KepalaLapas(
        id: id,
        nip: nip,
        nama: nama,
        blokJaga: blokJaga,
        selJaga: selJaga,
        statusTugas: statusTugas,
      );
    }
    if (role == 'Sipir') {
      return Sipir(
        id: id,
        nip: nip,
        nama: nama,
        blokJaga: blokJaga,
        selJaga: selJaga,
        statusTugas: statusTugas,
      );
    }

    throw FormatException('Role petugas tidak dikenal: $role.');
  }

  Map<String, Object?> toMap({String? password}) {
    return {
      if (id != null) 'id': id,
      'nama': nama,
      'nip': nip,
      'role': jabatan,
      'blok': labelPenugasan,
      'password': ?password,
    };
  }
}

class Administrasi extends Petugas {
  Administrasi({super.id, required super.nip, required super.nama})
    : super(jabatan: 'Administrasi');

  @override
  void lakukanTugas() {
    developer.log('Administrasi $nama mengelola akun SIMLAPAS.');
  }

  @override
  String getDeskripsiTugas() =>
      'Mengelola akun dan data administrasi SIMLAPAS.';
}
