// file: lib/model/vonis.dart

/// Class Vonis merepresentasikan putusan hukuman seorang narapidana.
/// [lamaHukuman] bernilai null untuk vonis seumur hidup.
class Vonis {
  final String noPerkara;
  final String jenisKejahatan;
  final int? lamaHukuman; // dalam hari
  final DateTime tanggalMulai;

  Vonis({
    required this.noPerkara,
    required this.jenisKejahatan,
    required this.lamaHukuman,
    required this.tanggalMulai,
  }) {
    if (lamaHukuman != null && lamaHukuman! < 0) {
      throw ArgumentError('Lama hukuman tidak boleh bernilai negatif.');
    }
  }

  /// Membuat vonis dari rentang tanggal mulai sampai tanggal bebas.
  factory Vonis.dariRentang({
    required String noPerkara,
    String jenisKejahatan = '-',
    required DateTime tanggalMulai,
    required DateTime? tanggalBebas,
  }) {
    return Vonis(
      noPerkara: noPerkara,
      jenisKejahatan: jenisKejahatan,
      lamaHukuman: tanggalBebas == null
          ? null
          : _selisihHari(tanggalMulai, tanggalBebas),
      tanggalMulai: tanggalMulai,
    );
  }

  bool get isSeumurHidup => lamaHukuman == null;

  /// Menghitung perkiraan tanggal bebas berdasarkan lama hukuman.
  DateTime? tanggalBebas() {
    final lama = lamaHukuman;
    if (lama == null) return null;
    return DateTime(
      tanggalMulai.year,
      tanggalMulai.month,
      tanggalMulai.day + lama,
    );
  }

  static int _selisihHari(DateTime dari, DateTime sampai) {
    final awal = DateTime.utc(dari.year, dari.month, dari.day);
    final akhir = DateTime.utc(sampai.year, sampai.month, sampai.day);
    return akhir.difference(awal).inDays;
  }
}
