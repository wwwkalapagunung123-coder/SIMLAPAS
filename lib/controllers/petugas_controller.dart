// file: lib/controllers/petugas_controller.dart
import '../model/petugas.dart';
import '../services/petugas_service.dart';

/// Controller: Menjembatani PetugasScreen dengan PetugasService.
class PetugasController {
  final PetugasService _petugasService;

  PetugasController({PetugasService? petugasService})
      : _petugasService = petugasService ?? PetugasService();

  Future<bool> canSetupInitialAdministrator() {
    return _petugasService.canSetupInitialAdministrator();
  }

  Future<int> setupInitialAdministrator({
    required String nama,
    required String nip,
    required String password,
  }) {
    return _petugasService.setupInitialAdministrator(
      nama: nama,
      nip: nip,
      password: password,
    );
  }

  Future<List<Petugas>> muatSemuaPetugas() async {
    return _petugasService.ambilSemuaPetugas();
  }

  Future<int> perbaruiPenugasanBlok({
    required int id,
    required String penugasan,
    required Petugas pelaku,
  }) async {
    return _petugasService.perbaruiPenugasanBlok(
      id: id,
      penugasan: penugasan,
      pelaku: pelaku,
    );
  }

  Future<int> perbaruiProfilPetugas({
    required int id,
    required String nama,
    required String nip,
    required String password,
    required String role,
    required Petugas pelaku,
    String? blok,
  }) async {
    return _petugasService.perbaruiProfilPetugas(
      id: id,
      nama: nama,
      nip: nip,
      password: password,
      role: role,
      pelaku: pelaku,
      blok: blok,
    );
  }

  Future<int> hapusPetugas(int id, {required Petugas pelaku}) async {
    return _petugasService.hapusPetugas(id, pelaku: pelaku);
  }
}
