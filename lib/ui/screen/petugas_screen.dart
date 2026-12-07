import 'package:flutter/material.dart';
import '../../controllers/blok_controller.dart';
import '../../controllers/petugas_controller.dart';
import '../../model/block.dart';
import '../../model/petugas.dart';
import 'login_screen.dart';

class PetugasScreen extends StatefulWidget {
  const PetugasScreen({super.key, this.loggedInUser = const {}});

  final Map<String, Object?> loggedInUser;

  @override
  State<PetugasScreen> createState() => _PetugasScreenState();
}

class _PetugasScreenState extends State<PetugasScreen> {
  final PetugasController _petugasController = PetugasController();
  final BlokController _blokController = BlokController();

  Petugas? get _pelaku {
    if (widget.loggedInUser['id'] is! int) return null;
    return Petugas.fromMap(widget.loggedInUser);
  }

  bool get _isAdministrasi => _pelaku?.isAdministrasi ?? false;

  // Fungsi Dialog Edit Penugasan (Mendukung: Tidak Bertugas, Blok Saja, atau Blok + Sel)
  void _tampilkanFormEditPetugas(BuildContext context, Petugas petugas) {
    final pelaku = _pelaku;
    if (pelaku == null || !pelaku.isAdministrasi) return;
    final id = petugas.id ?? 0;
    final nama = petugas.nama;
    final nip = petugas.nip;
    final role = petugas.jabatan;
    String? selectedBlok = petugas.isBertugas ? petugas.blokJaga : null;
    String? selectedSel = petugas.selJaga;

    final listBlokFuture = _blokController.muatSemuaBlok();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Penugasan Jaga - $nama'),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 400,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NIP: $nip · Jabatan: $role',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FutureBuilder<List<Blok>>(
                        future: listBlokFuture,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const LinearProgressIndicator();
                          }
                          if (snapshot.hasError) {
                            return Text(
                              'Gagal memuat database blok: ${snapshot.error}',
                            );
                          }

                          final listBlok = snapshot.data ?? [];

                          // Opsi pilihan blok ditambah opsi "-- Tidak Bertugas / Tanpa Blok --"
                          final blockOptions = listBlok
                              .map((b) => b.kode)
                              .where((name) => name.isNotEmpty)
                              .toList();

                          final selectedBlockData = listBlok
                              .where((b) => b.kode == selectedBlok)
                              .toList();

                          final kapasitasSel = selectedBlockData.isEmpty
                              ? 0
                              : selectedBlockData.first.kapasitasSel;

                          final selOptions = selectedBlockData.isEmpty
                              ? <String>[]
                              : List.generate(
                                  kapasitasSel,
                                  (index) =>
                                      '${selectedBlok!}-${(index + 1).toString().padLeft(2, '0')}',
                                );

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Pilih Blok Penugasan:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 6),

                              // Dropdown Blok (Bisa dikosongkan / Tidak Bertugas)
                              DropdownButtonFormField<String?>(
                                initialValue:
                                    blockOptions.contains(selectedBlok)
                                    ? selectedBlok
                                    : null,
                                hint: const Text(
                                  '-- Tidak Bertugas (Tanpa Blok) --',
                                ),
                                isExpanded: true,
                                items: [
                                  const DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text(
                                      '-- Tidak Bertugas (Tanpa Blok) --',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ),
                                  ...blockOptions.map((namaBlok) {
                                    return DropdownMenuItem<String?>(
                                      value: namaBlok,
                                      child: Text(namaBlok),
                                    );
                                  }),
                                ],
                                onChanged: (val) {
                                  setDialogState(() {
                                    selectedBlok = val;
                                    selectedSel =
                                        null; // Reset sel jika blok diubah/dikosongkan
                                  });
                                },
                                decoration: const InputDecoration(
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                              const SizedBox(height: 16),

                              const Text(
                                'Pilih Sel Spesifik (Opsional):',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 6),

                              // Dropdown Sel (Hanya aktif jika blok dipilih)
                              DropdownButtonFormField<String?>(
                                key: ValueKey('sel-petugas-$selectedBlok'),
                                initialValue: selOptions.contains(selectedSel)
                                    ? selectedSel
                                    : null,
                                hint: Text(
                                  selectedBlok == null
                                      ? 'Pilih blok terlebih dahulu'
                                      : '-- Jaga Seluruh Blok (Tanpa Sel Khusus) --',
                                ),
                                isExpanded: true,
                                items: [
                                  const DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text(
                                      '-- Jaga Seluruh Blok (Tanpa Sel Khusus) --',
                                    ),
                                  ),
                                  ...selOptions.map((sel) {
                                    return DropdownMenuItem<String?>(
                                      value: sel,
                                      child: Text('Sel $sel'),
                                    );
                                  }),
                                ],
                                onChanged: selectedBlok == null
                                    ? null
                                    : (val) {
                                        setDialogState(() {
                                          selectedSel = val;
                                        });
                                      },
                                decoration: const InputDecoration(
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    String penugasanTersimpan = '-';
                    if (selectedBlok != null) {
                      penugasanTersimpan = selectedSel != null
                          ? '$selectedBlok / $selectedSel'
                          : selectedBlok!;
                    }

                    await _petugasController.perbaruiPenugasanBlok(
                      id: id,
                      penugasan: penugasanTersimpan,
                      pelaku: pelaku,
                    );

                    if (!context.mounted) return;
                    Navigator.pop(context);
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Status penugasan petugas berhasil diperbarui!',
                        ),
                      ),
                    );
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _konfirmasiHapusPetugas(Petugas petugas) async {
    final id = petugas.id;
    final pelaku = _pelaku;
    if (id == null || pelaku == null || !_isAdministrasi) return;
    final messenger = ScaffoldMessenger.of(context);
    final isDeletingSelf = id == pelaku.id;

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isDeletingSelf ? 'Hapus akun Administrasi?' : 'Hapus data petugas?',
        ),
        content: Text(
          isDeletingSelf
              ? 'Akun ini akan dihapus dan Anda langsung keluar ke halaman login. Setup akun Administrasi tidak dapat diulang dari aplikasi.'
              : 'Data ${petugas.nama} (${petugas.nip}) akan dihapus dan akun tidak dapat digunakan untuk masuk.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red[700]),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!mounted || shouldDelete != true) return;

    try {
      final jumlahTerhapus = await _petugasController.hapusPetugas(
        id,
        pelaku: pelaku,
      );
      if (!mounted) return;
      if (jumlahTerhapus == 0) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Data petugas tidak ditemukan.')),
        );
        return;
      }
      if (isDeletingSelf) {
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
          (_) => false,
        );
        return;
      }
      setState(() {});
      messenger.showSnackBar(
        SnackBar(content: Text('Data ${petugas.nama} berhasil dihapus.')),
      );
    } catch (error, stackTrace) {
      debugPrint('Gagal menghapus petugas: $error\n$stackTrace');
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal menghapus data petugas.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SIMLAPAS / Petugas',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
              const SizedBox(height: 4),
              const Text(
                'Petugas',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF101828),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Kelola petugas, jabatan, dan penugasan blok sesuai kewenangan.',
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: FutureBuilder<List<Petugas>>(
              future: _petugasController.muatSemuaPetugas(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Gagal memuat data petugas: ${snapshot.error}'),
                  );
                }

                final listPetugas = snapshot.data ?? [];

                int totalPetugas = listPetugas.length;
                final jumlahKalapas = listPetugas
                    .where((petugas) => petugas.jabatan == 'Kepala Lapas')
                    .length;
                final jumlahSipir = listPetugas
                    .where((petugas) => petugas.jabatan == 'Sipir')
                    .length;
                final sedangBertugas = listPetugas
                    .where((petugas) => petugas.isBertugas)
                    .length;

                return Column(
                  children: [
                    Row(
                      children: [
                        _buildPetugasCard(
                          'Total petugas',
                          '$totalPetugas orang',
                        ),
                        const SizedBox(width: 16),
                        _buildPetugasCard(
                          'Sedang bertugas',
                          '$sedangBertugas orang',
                        ),
                        const SizedBox(width: 16),
                        _buildPetugasCard(
                          'Kepala lapas',
                          '$jumlahKalapas orang',
                        ),
                        const SizedBox(width: 16),
                        _buildPetugasCard('Sipir', '$jumlahSipir orang'),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey[200]!),
                        ),
                        child: listPetugas.isEmpty
                            ? const Center(
                                child: Text(
                                  'Belum ada data petugas terdaftar.',
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: listPetugas.length,
                                itemBuilder: (context, index) {
                                  final petugas = listPetugas[index];
                                  final blok = petugas.labelPenugasan;
                                  final statusLabel = petugas.isBertugas
                                      ? 'Bertugas'
                                      : petugas.isAdministrasi
                                      ? 'Administrasi'
                                      : 'Tidak Bertugas';

                                  return _buildPetugasRow(
                                    context,
                                    petugas,
                                    petugas.nama,
                                    petugas.nip,
                                    petugas.jabatan,
                                    petugas.isAdministrasi
                                        ? 'Administrasi'
                                        : petugas.shift ?? 'Belum tercatat',
                                    blok,
                                    statusLabel,
                                  );
                                },
                              ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPetugasCard(String title, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF101828),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPetugasRow(
    BuildContext context,
    Petugas petugas,
    String name,
    String nip,
    String jabatan,
    String shift,
    String blok,
    String status,
  ) {
    final bool isBertugas = status == 'Bertugas';
    final petugasInfo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        const SizedBox(height: 2),
        Text(
          'NIP: $nip · Jabatan: $jabatan',
          style: TextStyle(color: Colors.grey[600], fontSize: 11),
        ),
        const SizedBox(height: 2),
        Text(
          petugas.getDeskripsiTugas(),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Colors.grey[500], fontSize: 11),
        ),
      ],
    );
    final penugasan = Text(
      'Shift: $shift (Penugasan: $blok)',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: Colors.grey[600], fontSize: 12),
    );
    final statusBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isBertugas ? Colors.teal[50] : Colors.grey[200],
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: isBertugas ? Colors.teal[800] : Colors.grey[700],
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
    final editButton = _isAdministrasi
        ? IconButton(
            icon: const Icon(Icons.edit, size: 18, color: Color(0xFF0F766E)),
            onPressed: () => _tampilkanFormEditPetugas(context, petugas),
            tooltip: 'Edit Penugasan Blok & Sel',
          )
        : const SizedBox.shrink();
    final deleteButton = _isAdministrasi
        ? IconButton(
            key: ValueKey('hapus-petugas-${petugas.id}'),
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: 18,
              color: Colors.red,
            ),
            onPressed: () => _konfirmasiHapusPetugas(petugas),
            tooltip: 'Hapus petugas',
          )
        : const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 700) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                petugasInfo,
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: penugasan),
                    const SizedBox(width: 6),
                    statusBadge,
                    editButton,
                    deleteButton,
                  ],
                ),
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: petugasInfo),
              const SizedBox(width: 16),
              Flexible(child: penugasan),
              const SizedBox(width: 12),
              statusBadge,
              editButton,
              deleteButton,
            ],
          );
        },
      ),
    );
  }
}
