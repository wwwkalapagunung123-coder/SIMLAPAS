import 'package:flutter/material.dart';
import '../../controllers/persetujuan_controller.dart';
import '../../model/kepala_sipir.dart';
import '../../model/narapidana.dart';

class PersetujuanScreen extends StatefulWidget {
  const PersetujuanScreen({super.key, this.loggedInUser = const {}});

  final Map<String, Object?> loggedInUser;

  @override
  State<PersetujuanScreen> createState() => _PersetujuanScreenState();
}

class _PersetujuanScreenState extends State<PersetujuanScreen> {
  final PersetujuanController _controller = PersetujuanController();
  final TextEditingController _hariRemisiController = TextEditingController();
  final TextEditingController _bulanRemisiController = TextEditingController();
  final TextEditingController _tahunRemisiController = TextEditingController();

  late final KepalaLapas _kalapas = KepalaLapas(
    nip: widget.loggedInUser['nip']?.toString() ?? '-',
    nama: widget.loggedInUser['nama']?.toString() ?? 'Kepala Lapas',
    periodeJabatan: '-',
    unitKerja: 'Lapas',
  );

  int _selectedTabIndex = 0;
  int _selectedNapiIndex = 0;
  List<Narapidana> _daftarNapi = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  @override
  void dispose() {
    _hariRemisiController.dispose();
    _bulanRemisiController.dispose();
    _tahunRemisiController.dispose();
    super.dispose();
  }

  Future<void> _muatData() async {
    setState(() => _isLoading = true);
    final data = await _controller.muatUsulanDariDatabase();
    if (mounted) {
      setState(() {
        _daftarNapi = data;
        _isLoading = false;
        if (_selectedNapiIndex >= data.length) {
          _selectedNapiIndex = 0;
        }
      });
    }
  }

  int? _parseKomponenRemisi(TextEditingController controller) {
    final teks = controller.text.trim();
    if (teks.isEmpty) return 0;

    final jumlah = int.tryParse(teks);
    if (jumlah == null || jumlah < 0) return null;
    return jumlah;
  }

  Widget _fieldRemisi(String label, TextEditingController controller) {
    return SizedBox(
      width: 84,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }

  Future<void> _prosesSetujuiRemisi(Narapidana napi) async {
    final hari = _parseKomponenRemisi(_hariRemisiController);
    final bulan = _parseKomponenRemisi(_bulanRemisiController);
    final tahun = _parseKomponenRemisi(_tahunRemisiController);
    if (hari == null ||
        bulan == null ||
        tahun == null ||
        (hari == 0 && bulan == 0 && tahun == 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Masukkan angka 0 atau lebih dan isi minimal satu komponen remisi.',
          ),
        ),
      );
      return;
    }

    final remisi = MasaRemisi(hari: hari, bulan: bulan, tahun: tahun);
    bool sukses;
    try {
      sukses = await _controller.setujuiRemisi(
        kalapas: _kalapas,
        napi: napi,
        remisi: remisi,
      );
    } catch (error, stackTrace) {
      debugPrint('Gagal menerapkan remisi: $error\n$stackTrace');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jumlah remisi tidak sesuai masa tahanan tersisa.'),
        ),
      );
      return;
    }

    if (sukses && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Remisi ${remisi.label} untuk ${napi.nama} berhasil disetujui oleh ${_kalapas.nama}.',
          ),
          backgroundColor: const Color(0xFF0F766E),
        ),
      );
      _hariRemisiController.clear();
      _bulanRemisiController.clear();
      _tahunRemisiController.clear();
      await _muatData();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Remisi tidak dapat dihitung untuk hukuman seumur hidup.',
          ),
        ),
      );
    }
  }

  Future<void> _prosesSetujuiPembebasan(Narapidana napi) async {
    final sukses = await _controller.setujuiPembebasan(
      kalapas: _kalapas,
      napi: napi,
    );

    if (sukses && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pembebasan bersyarat ${napi.nama} berhasil disetujui.',
          ),
          backgroundColor: Colors.blue[800],
        ),
      );
      await _muatData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final usulanAktif =
        _daftarNapi.isNotEmpty && _selectedNapiIndex < _daftarNapi.length
        ? _daftarNapi[_selectedNapiIndex]
        : null;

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
                      'SIMLAPAS / Persetujuan',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Persetujuan Kepala Lapas',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF101828),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tinjau dan proses hak narapidana sesuai kewenangan ${_kalapas.nama}.',
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _muatData,
                icon: const Icon(Icons.refresh),
                tooltip: 'refresh',
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Tab Kategori Usulan
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _buildTabButton('Usulan Remisi (${_daftarNapi.length})', 0),
              _buildTabButton(
                'Pembebasan Bersyarat (${_daftarNapi.length})',
                1,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Konten Utama
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _daftarNapi.isEmpty
                ? Center(
                    child: Text(
                      'Tidak ada narapidana aktif untuk ${_selectedTabIndex == 0 ? 'usulan remisi' : 'usulan pembebasan bersyarat'}.',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 800;
                      return Flex(
                        direction: isCompact ? Axis.vertical : Axis.horizontal,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Kolom Kiri: Daftar Narapidana Riil dari Database
                          Expanded(
                            flex: 2,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey[200]!),
                              ),
                              child: ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: _daftarNapi.length,
                                itemBuilder: (context, index) {
                                  final napi = _daftarNapi[index];
                                  final isSelected =
                                      index == _selectedNapiIndex;
                                  return InkWell(
                                    onTap: () {
                                      setState(() {
                                        _selectedNapiIndex = index;
                                      });
                                    },
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? Colors.teal[50]
                                            : Colors.grey[50],
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: isSelected
                                              ? const Color(0xFF0F766E)
                                              : Colors.transparent,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: LayoutBuilder(
                                              builder: (context, itemConstraints) {
                                                final isNarrow =
                                                    itemConstraints.maxWidth <
                                                    500;
                                                final identity = Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      napi.nama,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                    Text(
                                                      napi.noRegistrasi,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: Colors.grey[600],
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ],
                                                );
                                                final details = Column(
                                                  crossAxisAlignment: isNarrow
                                                      ? CrossAxisAlignment.start
                                                      : CrossAxisAlignment.end,
                                                  children: [
                                                    Text(
                                                      '${napi.blok} / ${napi.selNomor}',
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: Color(
                                                          0xFF0F766E,
                                                        ),
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                    Text(
                                                      'Sisa: ${napi.sisaMasaTahananLabel}',
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: Colors.grey[600],
                                                        fontSize: 11,
                                                      ),
                                                    ),
                                                  ],
                                                );

                                                return isNarrow
                                                    ? Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .stretch,
                                                        children: [
                                                          identity,
                                                          const SizedBox(
                                                            height: 8,
                                                          ),
                                                          details,
                                                        ],
                                                      )
                                                    : Row(
                                                        children: [
                                                          Expanded(
                                                            child: identity,
                                                          ),
                                                          const SizedBox(
                                                            width: 8,
                                                          ),
                                                          Flexible(
                                                            child: details,
                                                          ),
                                                        ],
                                                      );
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          SizedBox(
                            width: isCompact ? 0 : 16,
                            height: isCompact ? 16 : 0,
                          ),

                          // Kolom Kanan: Detail & Eksekusi Method OOP
                          if (usulanAktif != null)
                            Expanded(
                              flex: 3,
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey[200]!),
                                ),
                                child: SingleChildScrollView(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              'Tinjauan ${_selectedTabIndex == 0 ? 'Usulan Remisi' : 'Usulan Pembebasan Bersyarat'}',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.teal[50],
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              usulanAktif.status,
                                              style: TextStyle(
                                                color: Colors.teal[800],
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        usulanAktif.nama,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '${usulanAktif.noRegistrasi} · ${usulanAktif.blok} / ${usulanAktif.selNomor}',
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                          fontSize: 13,
                                        ),
                                      ),
                                      const Divider(height: 24),

                                      if (_selectedTabIndex == 0) ...[
                                        Wrap(
                                          spacing: 10,
                                          runSpacing: 10,
                                          children: [
                                            _buildInfoVonisBox(
                                              'Sisa Masa Tahanan',
                                              usulanAktif.sisaMasaTahananLabel,
                                              Colors.grey[100]!,
                                              Colors.grey[800]!,
                                            ),
                                            _buildInfoVonisBox(
                                              'Estimasi Bebas',
                                              usulanAktif.estimasiBebasLabel,
                                              Colors.blue[50]!,
                                              Colors.blue[800]!,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 18),
                                        if (usulanAktif.estimasiBebas == null)
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: Colors.amber[50],
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: const Text(
                                              'Vonis seumur hidup tidak memiliki estimasi tanggal bebas untuk dihitung dengan remisi.',
                                              style: TextStyle(
                                                color: Color(0xFF92400E),
                                                fontSize: 12,
                                              ),
                                            ),
                                          )
                                        else ...[
                                          const Text(
                                            'Atur jumlah remisi',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: [
                                              _fieldRemisi(
                                                'Hari',
                                                _hariRemisiController,
                                              ),
                                              _fieldRemisi(
                                                'Bulan',
                                                _bulanRemisiController,
                                              ),
                                              _fieldRemisi(
                                                'Tahun',
                                                _tahunRemisiController,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'Kolom boleh digabung; bagian yang kosong dihitung 0. Tanggal bebas disesuaikan setelah disetujui.',
                                            style: TextStyle(
                                              color: Colors.grey[600],
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ] else
                                        Wrap(
                                          spacing: 10,
                                          runSpacing: 10,
                                          children: [
                                            _buildInfoVonisBox(
                                              'Status saat ini',
                                              usulanAktif.status,
                                              Colors.grey[100]!,
                                              Colors.grey[800]!,
                                            ),
                                            _buildInfoVonisBox(
                                              'Jika disetujui',
                                              'Bebas Bersyarat',
                                              Colors.blue[50]!,
                                              Colors.blue[800]!,
                                            ),
                                            _buildInfoVonisBox(
                                              'Masa tahanan',
                                              usulanAktif.sisaMasaTahananLabel,
                                              Colors.teal[50]!,
                                              Colors.teal[800]!,
                                            ),
                                          ],
                                        ),
                                      const SizedBox(height: 16),

                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          if (_selectedTabIndex == 0)
                                            ElevatedButton(
                                              onPressed:
                                                  usulanAktif.estimasiBebas ==
                                                      null
                                                  ? null
                                                  : () => _prosesSetujuiRemisi(
                                                      usulanAktif,
                                                    ),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: const Color(
                                                  0xFF0F766E,
                                                ),
                                                foregroundColor: Colors.white,
                                              ),
                                              child: const Text(
                                                'Setujui Remisi',
                                              ),
                                            )
                                          else
                                            OutlinedButton(
                                              onPressed: () =>
                                                  _prosesSetujuiPembebasan(
                                                    usulanAktif,
                                                  ),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    Colors.blue[800],
                                              ),
                                              child: const Text(
                                                'Setujui Pembebasan Bersyarat',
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
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(String title, int index) {
    final isActive = _selectedTabIndex == index;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedTabIndex = index;
        });
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF0F766E) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive ? const Color(0xFF0F766E) : Colors.grey[400]!,
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.grey[700],
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildInfoVonisBox(
    String title,
    String value,
    Color bgColor,
    Color textColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(title, style: TextStyle(color: textColor, fontSize: 11)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
