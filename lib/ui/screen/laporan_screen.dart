import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../../controllers/laporan_controller.dart';
import '../../services/docx_report_exporter.dart';

class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key});

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen> {
  final LaporanController _controller = LaporanController();
  final DocxReportExporter _docxExporter = DocxReportExporter();
  String? _hasilLaporanPolimorfis;
  bool _isLoading = false;
  Map<String, dynamic> _stats = {};
  String _namaLapas = 'Lapas (Belum Diatur)';
  String _alamatLapas = '-';

  @override
  void initState() {
    super.initState();
    _muatDataLaporan();
  }

  Future<void> _muatDataLaporan() async {
    final stats = await _controller.muatRingkasanLaporan();
    final profil = await _controller.muatProfilPenjara();
    if (mounted) {
      setState(() {
        _stats = stats;
        _namaLapas = profil['nama'] ?? 'Lapas (Belum Diatur)';
        _alamatLapas = profil['alamat'] ?? '-';
      });
    }
  }

  Future<void> _tampilkanDialogProfilLapas() async {
    final namaController = TextEditingController(
      text: _namaLapas == 'Lapas (Belum Diatur)' ? '' : _namaLapas,
    );
    final alamatController = TextEditingController(
      text: _alamatLapas == '-' ? '' : _alamatLapas,
    );

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Atur Profil Lapas'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: namaController,
                decoration: const InputDecoration(
                  labelText: 'Nama Lapas',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: alamatController,
                decoration: const InputDecoration(
                  labelText: 'Alamat Lapas',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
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
              final nama = namaController.text.trim();
              final alamat = alamatController.text.trim();
              if (nama.isEmpty || alamat.isEmpty) return;

              await _controller.simpanProfilPenjara(nama: nama, alamat: alamat);
              if (!context.mounted) return;
              Navigator.pop(context);
              _muatDataLaporan();
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<_ReportMetadata?> _editReportMetadata() async {
    final formKey = GlobalKey<FormState>();
    var title = 'Laporan Operasional Lapas';
    var lapasName = _namaLapas == 'Lapas (Belum Diatur)' ? '' : _namaLapas;
    var address = _alamatLapas == '-' ? '' : _alamatLapas;
    var reportDate = DateTime.now().toIso8601String().substring(0, 10);
    var description =
        'Laporan ini memuat ringkasan operasional lapas, kondisi hunian, data petugas, dan daftar narapidana yang telah dibebaskan.';
    var notes = '';

    return showDialog<_ReportMetadata>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit laporan sebelum diunduh'),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(dialogContext).size.height * 0.6,
          ),
          child: SizedBox(
            width: 460,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      initialValue: title,
                      decoration: const InputDecoration(
                        labelText: 'Judul laporan',
                        border: OutlineInputBorder(),
                      ),
                      validator: _requiredFieldValidator,
                      onSaved: (value) => title = value!.trim(),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: lapasName,
                      decoration: const InputDecoration(
                        labelText: 'Nama lapas',
                        border: OutlineInputBorder(),
                      ),
                      validator: _requiredFieldValidator,
                      onSaved: (value) => lapasName = value!.trim(),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: address,
                      decoration: const InputDecoration(
                        labelText: 'Alamat lapas',
                        border: OutlineInputBorder(),
                      ),
                      validator: _requiredFieldValidator,
                      onSaved: (value) => address = value!.trim(),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: reportDate,
                      decoration: const InputDecoration(
                        labelText: 'Tanggal laporan (YYYY-MM-DD)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final date = DateTime.tryParse(value?.trim() ?? '');
                        if (date == null ||
                            date.toIso8601String().substring(0, 10) !=
                                value?.trim()) {
                          return 'Gunakan format tanggal YYYY-MM-DD.';
                        }
                        return null;
                      },
                      onSaved: (value) => reportDate = value!.trim(),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: description,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi laporan',
                        hintText: 'Jelaskan isi atau tujuan laporan.',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                      onSaved: (value) => description = value?.trim() ?? '',
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: notes,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (opsional)',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                      onSaved: (value) => notes = value?.trim() ?? '',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Angka dan daftar narapidana tetap diambil dari database.',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              formKey.currentState!.save();
              Navigator.pop(
                dialogContext,
                _ReportMetadata(
                  title: title,
                  lapasName: lapasName,
                  address: address,
                  reportDate: reportDate,
                  description: description,
                  notes: notes,
                ),
              );
            },
            icon: const Icon(Icons.download),
            label: const Text('Buat file Word'),
          ),
        ],
      ),
    );
  }

  String? _requiredFieldValidator(String? value) {
    if (value == null || value.trim().isEmpty) return 'Bagian ini wajib diisi.';
    return null;
  }

  Future<void> _generateLaporan() async {
    final metadata = await _editReportMetadata();
    if (metadata == null || !mounted) return;

    setState(() => _isLoading = true);
    try {
      final stats = await _controller.muatRingkasanLaporan();
      final laporan = await _controller.buatLaporanResmi();
      final releasedInmates =
          stats['daftarNapiDibebaskan'] as List<Map<String, Object?>>? ??
          const <Map<String, Object?>>[];
      final document = _docxExporter.createReport(
        title: metadata.title,
        lapasName: metadata.lapasName,
        address: metadata.address,
        reportDate: metadata.reportDate,
        description: metadata.description,
        notes: metadata.notes,
        activeInmates: (stats['totalNapiAktif'] as num?)?.toInt() ?? 0,
        totalCapacity: (stats['totalKapasitas'] as num?)?.toInt() ?? 0,
        occupancy: '${stats['okupansiPersen'] ?? '0'}%',
        staffOnDuty: (stats['petugasBertugas'] as num?)?.toInt() ?? 0,
        totalStaff: (stats['totalPetugas'] as num?)?.toInt() ?? 0,
        releasedInmates: releasedInmates,
      );
      final savedUri = await FilePicker.saveFile(
        fileName: 'Laporan_SIMLAPAS_${metadata.reportDate}.docx',
        bytes: document,
        mimeType:
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        dialogTitle: 'Simpan laporan Word',
      );
      if (savedUri == null || !mounted) return;

      setState(() {
        _stats = stats;
        _hasilLaporanPolimorfis = laporan;
      });
      final savedLocation = savedUri.scheme == 'file'
          ? savedUri.toFilePath()
          : savedUri.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Laporan Word berhasil disimpan: $savedLocation. Buka file untuk mencetak.',
          ),
        ),
      );
    } catch (error, stackTrace) {
      debugPrint(
        'Gagal membuat atau menyimpan laporan Word: $error\n$stackTrace',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuat atau menyimpan laporan Word: $error'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final penghuniAktif = '${_stats['totalNapiAktif'] ?? 0} orang';
    final kapasitas = '${_stats['totalKapasitas'] ?? 0} tempat';
    final okupansi = '${_stats['okupansiPersen'] ?? 0}%';
    final petugasBertugas =
        '${_stats['petugasBertugas'] ?? 0} / ${_stats['totalPetugas'] ?? 0}';
    final napiDibebaskan =
        _stats['daftarNapiDibebaskan'] as List<Map<String, Object?>>? ??
        const <Map<String, Object?>>[];
    final totalNapiDibebaskan = _stats['totalNapiDibebaskan'] ?? 0;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SIMLAPAS / Laporan Lapas',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Laporan lapas',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF101828),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Data diolah riil dari SQLite via LaporanController & Interface Laporan.',
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _tampilkanDialogProfilLapas,
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text('Atur Profil'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _generateLaporan,
                    icon: _isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.download, size: 16),
                    label: const Text('Edit & unduh Word'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Area Pratinjau Laporan
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            _namaLapas.toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.teal[50],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _hasilLaporanPolimorfis != null
                                ? 'Laporan Terkini'
                                : 'Siap unduh',
                            style: TextStyle(
                              color: Colors.teal[800],
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      _alamatLapas,
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                    const Divider(height: 32),
                    const Text(
                      'Laporan Operasional Lapas (Interface Laporan)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'Tanggal: ${DateTime.now().toLocal().toString().substring(0, 10)}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                    const SizedBox(height: 24),

                    if (_hasilLaporanPolimorfis != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.teal[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFF0F766E).withAlpha(80),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Ringkasan Polimorfisme (Penjara.buatLaporan()):',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: Color(0xFF0F766E),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _hasilLaporanPolimorfis!,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF101828),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Ringkasan Data Riil dalam Laporan
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildLaporanInfoBox(
                          'Penghuni aktif (DB)',
                          penghuniAktif,
                        ),
                        _buildLaporanInfoBox('Kapasitas Total', kapasitas),
                        _buildLaporanInfoBox('Tingkat Okupansi', okupansi),
                        _buildLaporanInfoBox(
                          'Petugas bertugas',
                          petugasBertugas,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Narapidana yang telah dibebaskan',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Text('$totalNapiDibebaskan orang'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 160,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[200]!),
                        ),
                        child: napiDibebaskan.isEmpty
                            ? const Center(
                                child: Text(
                                  'Belum ada data napi yang dibebaskan.',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                itemCount: napiDibebaskan.length,
                                separatorBuilder: (context, index) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final napi = napiDibebaskan[index];
                                  return ListTile(
                                    dense: true,
                                    leading: const Icon(
                                      Icons.verified_outlined,
                                      color: Color(0xFF0F766E),
                                    ),
                                    title: Text(
                                      napi['nama']?.toString() ?? '-',
                                    ),
                                    subtitle: Text(
                                      'No. registrasi: ${napi['noReg'] ?? '-'}',
                                    ),
                                    trailing: Text(
                                      napi['status']?.toString() ?? '-',
                                      style: TextStyle(
                                        color: Colors.teal[800],
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Sumber Data: SQLite\n(Clean MVC + OOP)',
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                        Text(
                          'SIMLAPAS',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLaporanInfoBox(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: Color(0xFF101828),
          ),
        ),
      ],
    );
  }
}

class _ReportMetadata {
  const _ReportMetadata({
    required this.title,
    required this.lapasName,
    required this.address,
    required this.reportDate,
    required this.description,
    required this.notes,
  });

  final String title;
  final String lapasName;
  final String address;
  final String reportDate;
  final String description;
  final String notes;
}
