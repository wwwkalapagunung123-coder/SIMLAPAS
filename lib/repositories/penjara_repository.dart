// file: lib/repositories/penjara_repository.dart
import '../helpers/database_helper.dart';
import '../model/penjara.dart';
import '../model/block.dart';
import '../model/sel.dart';
import '../model/narapidana.dart';

class PenjaraRepository {
  /// Membaca struktur lengkap objek Penjara dari SQLite secara dinamis
  static Future<Penjara> loadPenjaraFromDatabase() async {
    final profile = await DatabaseHelper.instance.getPenjaraProfile();
    final nama = profile?['nama']?.toString() ?? 'Lapas (Belum Diatur)';
    final alamat = profile?['alamat']?.toString() ?? '-';

    final lapas = Penjara(nama: nama, alamat: alamat);

    // 1. Ambil semua blok dari DB
    final listBlokMap = await DatabaseHelper.instance.getAllBlok();
    final listNapiMap = await DatabaseHelper.instance.getAllNarapidana();

    for (var bMap in listBlokMap) {
      final blok = Blok.fromMap(bMap);
      lapas.tambahBlok(blok);
    }

    // 2. Hubungkan napi ke sel masing-masing di dalam blok
    for (var nMap in listNapiMap) {
      final napi = Narapidana.fromMap(nMap);
      if (napi.status == 'Bebas' || napi.status == 'Bebas Bersyarat') {
        continue;
      }

      for (var blok in lapas.daftarBlok) {
        if (blok.kode == napi.blok) {
          Sel? targetSel;
          for (var sel in blok.daftarSel) {
            if (sel.nomor == napi.selNomor) {
              targetSel = sel;
              break;
            }
          }
          if (targetSel == null) {
            targetSel = Sel(nomor: napi.selNomor, kapasitas: 6);
            blok.tambahSel(targetSel);
          }
          targetSel.masukkan(napi);
          break;
        }
      }
    }

    return lapas;
  }

  /// Menyimpan atau memperbarui profil nama & alamat Lapas ke SQLite
  static Future<void> savePenjaraProfile({
    required String nama,
    required String alamat,
  }) async {
    await DatabaseHelper.instance.savePenjaraProfile(
      nama: nama.trim(),
      alamat: alamat.trim(),
    );
  }
}
