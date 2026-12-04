// file: lib/controllers/blok_controller.dart
import '../model/block.dart';
import '../model/narapidana.dart';
import '../repositories/blok_repository.dart';
import '../repositories/narapidana_repository.dart';

/// Controller: Menjembatani BlokSelScreen dengan BlokRepository & NarapidanaRepository.
class BlokController {
  final BlokRepository _blokRepo;
  final NarapidanaRepository _napiRepo;

  BlokController({
    BlokRepository? blokRepo,
    NarapidanaRepository? napiRepo,
  })  : _blokRepo = blokRepo ?? BlokRepository(),
        _napiRepo = napiRepo ?? NarapidanaRepository();

  Future<List<Blok>> muatSemuaBlok() {
    return _blokRepo.getAllBlok();
  }

  Future<int> tambahBlokBaru({
    required String namaBlok,
    required int kapasitasSel,
    required int maksPenghuni,
    required String tingkatKeamanan,
  }) {
    final blok = Blok(
      kode: namaBlok,
      kapasitasSel: kapasitasSel,
      maksPenghuni: maksPenghuni,
      tingkatKeamanan: tingkatKeamanan,
    );
    return _blokRepo.insertBlok(blok);
  }

  Future<int> hitungPenghuniBlok(String namaBlok) {
    return _blokRepo.getJumlahNapiByBlok(namaBlok);
  }

  Future<List<Narapidana>> muatNarapidanaByBlok(String namaBlok) {
    return _napiRepo.getNarapidanaByBlok(namaBlok);
  }
}
