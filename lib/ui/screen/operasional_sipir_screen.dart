import 'package:flutter/material.dart';

import '../../controllers/operasional_sipir_controller.dart';
import '../../controllers/blok_controller.dart';
import '../../model/block.dart';
import '../../model/narapidana.dart';

class OperasionalSipirScreen extends StatefulWidget {
  const OperasionalSipirScreen({super.key, required this.loggedInUser});

  final Map<String, dynamic> loggedInUser;

  @override
  State<OperasionalSipirScreen> createState() => _OperasionalSipirScreenState();
}

class _OperasionalSipirScreenState extends State<OperasionalSipirScreen> {
  final OperasionalSipirController _controller = OperasionalSipirController();
  final BlokController _blokController = BlokController();
  final _namaNapiController = TextEditingController();
  final _noRegController = TextEditingController();
  final _keteranganInsidenController = TextEditingController();

  // Variabel untuk Pilihan Blok & Sel secara dinamis dari database
  String? _selectedBlokTujuan;
  String? _selectedSelTujuan;
  List<String> _listSelTersedia = [];
  DateTime? _tanggalMasuk;
  DateTime? _estimasiBebas;
  bool _seumurHidup = false;

  @override
  void dispose() {
    _namaNapiController.dispose();
    _noRegController.dispose();
    _keteranganInsidenController.dispose();
    super.dispose();
  }

  String get _blokJaga => widget.loggedInUser['blok']?.toString() ?? 'Blok A';

  Future<void> _pilihTanggalMasuk() async {
    final hariIni = DateTime.now();
    final tanggal = await showDatePicker(
      context: context,
      initialDate: _tanggalMasuk ?? hariIni,
      firstDate: DateTime(1900),
      lastDate: hariIni,
      helpText: 'Pilih tanggal masuk',
    );
    if (tanggal != null) {
      setState(() {
        _tanggalMasuk = tanggal;
        if (_estimasiBebas != null &&
            _estimasiBebas!.isBefore(tanggal)) {
          _estimasiBebas = null;
        }
      });
    }
  }

  Future<void> _pilihTanggalBebas() async {
    final tanggalMasuk = _tanggalMasuk;
    if (tanggalMasuk == null) {
      _showMessage('Pilih tanggal masuk terlebih dahulu.');
      return;
    }

    final tanggal = await showDatePicker(
      context: context,
      initialDate: _estimasiBebas != null &&
              !_estimasiBebas!.isBefore(tanggalMasuk)
          ? _estimasiBebas!
          : tanggalMasuk,
      firstDate: tanggalMasuk,
      lastDate: DateTime(2100),
      helpText: 'Pilih estimasi tanggal bebas',
    );
    if (tanggal != null) {
      setState(() => _estimasiBebas = tanggal);
    }
  }

  Widget _buildDateField({
    required String label,
    required DateTime? value,
    required VoidCallback onTap,
    bool enabled = true,
    String? hint,
  }) {
    final dateText = value == null
        ? hint ?? 'Pilih tanggal'
        : value.toIso8601String().substring(0, 10);
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
          suffixIcon: Icon(
            Icons.calendar_month_rounded,
            color: enabled ? const Color(0xFF0F766E) : Colors.grey,
          ),
        ),
        child: Text(
          dateText,
          style: TextStyle(
            color: enabled ? const Color(0xFF101828) : Colors.grey,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Future<void> _simpanNarapidanaBaru() async {
    final nama = _namaNapiController.text.trim();
    final noReg = _noRegController.text.trim();
    final keteranganInsiden = _keteranganInsidenController.text.trim();

    if (nama.isEmpty ||
        noReg.isEmpty ||
        _selectedBlokTujuan == null ||
        _selectedSelTujuan == null) {
      _showMessage('Nama, No. Registrasi, Blok, dan Sel wajib diisi/dipilih!');
      return;
    }
    if (_tanggalMasuk == null) {
      _showMessage('Tanggal masuk wajib dipilih.');
      return;
    }
    if (!_seumurHidup && _estimasiBebas == null) {
      _showMessage('Pilih estimasi tanggal bebas atau tandai seumur hidup.');
      return;
    }
    if (_estimasiBebas != null &&
        _estimasiBebas!.isBefore(_tanggalMasuk!)) {
      _showMessage('Tanggal bebas tidak boleh sebelum tanggal masuk.');
      return;
    }

    try {
      await _controller.simpanNarapidanaBaru(
        nama: nama,
        noReg: noReg,
        blokNama: _selectedBlokTujuan!,
        selNomor: _selectedSelTujuan!,
        tanggalMasuk: _tanggalMasuk!,
        estimasiBebas: _seumurHidup ? null : _estimasiBebas,
        keteranganInsiden: keteranganInsiden.isEmpty ? null : keteranganInsiden,
        nipPetugas: widget.loggedInUser['nip']?.toString() ?? 'SIPIR-01',
      );
    } catch (error, stackTrace) {
      debugPrint('Gagal menyimpan narapidana dan insiden: $error\n$stackTrace');
      if (mounted) {
        _showMessage('Gagal menyimpan data narapidana atau insiden.');
      }
      return;
    }

    if (!mounted) return;
    _namaNapiController.clear();
    _noRegController.clear();
    _keteranganInsidenController.clear();
    setState(() {
      _selectedBlokTujuan = null;
      _selectedSelTujuan = null;
      _listSelTersedia.clear();
      _tanggalMasuk = null;
      _estimasiBebas = null;
      _seumurHidup = false;
    });
    _showMessage(
      keteranganInsiden.isEmpty
          ? 'Berhasil menambahkan data narapidana ke sel terpilih!'
          : 'Data narapidana dan insiden berhasil disimpan!',
    );
  }

  Future<void> _ubahStatusNapi(Narapidana napi, String statusBaru) async {
    try {
      await _controller.ubahStatusNarapidana(napi.noRegistrasi, statusBaru);
    } catch (error, stackTrace) {
      debugPrint('Gagal memperbarui status narapidana: $error\n$stackTrace');
      if (mounted) _showMessage('Gagal memperbarui status narapidana.');
      return;
    }

    if (mounted) setState(() {});
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  static const Color _textDarkColor = Color(0xFF101828);

  @override
  Widget build(BuildContext context) {
    final namaPetugas =
        widget.loggedInUser['nama']?.toString() ?? 'Petugas Sipir';
    final nipPetugas = widget.loggedInUser['nip']?.toString() ?? '-';

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header Halaman
          _buildHeader(),
          const SizedBox(height: 24),

          // 2. Banner Informasi Petugas Bertugas
          _buildOfficerBanner(namaPetugas: namaPetugas, nipPetugas: nipPetugas),
          const SizedBox(height: 24),

          // 3. Area Konten Utama (Daftar Napi & Form Insiden)
          Expanded(child: _buildMainContent()),
        ],
      ),
    );
  }

  // ==========================================
  // SUB-KOMPONEN UI
  // ==========================================

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SIMLAPAS / Operasional Sipir',
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        const SizedBox(height: 4),
        const Text(
          'Operasional sipir',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: _textDarkColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Pengelolaan narapidana dan pencatatan insiden untuk $_blokJaga.',
          style: TextStyle(color: Colors.grey[600], fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildOfficerBanner({
    required String namaPetugas,
    required String nipPetugas,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Wrap(
        spacing: 24,
        runSpacing: 12,
        children: [
          _buildInfoSipir('Petugas Bertugas', '$namaPetugas (NIP: $nipPetugas)'),
          _buildInfoSipir('Blok Penjagaan', 'Menjaga khusus $_blokJaga'),
          _buildInfoSipir('Pengelolaan', 'Penghuni dan catatan kejadian'),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 900;
        return Flex(
          direction: compact ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 3, child: _buildNarapidanaList()),
            SizedBox(width: compact ? 0 : 16, height: compact ? 16 : 0),
            Expanded(flex: 2, child: _buildForms()),
          ],
        );
      },
    );
  }

  Widget _buildNarapidanaList() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: FutureBuilder<List<Narapidana>>(
        future: _controller.muatNarapidanaByBlok(_blokJaga),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Gagal memuat daftar narapidana: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }
          final listNapi = snapshot.data ?? [];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Daftar Penghuni & Status Absensi $_blokJaga',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 12),
              if (listNapi.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'Belum ada narapidana terdaftar di $_blokJaga.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[500]),
                  ),
                ),
              for (final napi in listNapi) _buildAbsenRow(napi),
            ],
          );
        },
      ),
    );
  }

  Widget _buildForms() {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _formDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tambah Narapidana dan Catat Insiden',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _namaNapiController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Narapidana',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _noRegController,
                  decoration: const InputDecoration(
                    labelText: 'No. Registrasi',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                _buildDateField(
                  label: 'Tanggal Masuk',
                  value: _tanggalMasuk,
                  onTap: _pilihTanggalMasuk,
                  hint: 'Wajib diisi',
                ),
                const SizedBox(height: 10),
                Material(
                  color: Colors.transparent,
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: _seumurHidup,
                    title: const Text(
                      'Hukuman seumur hidup',
                      style: TextStyle(fontSize: 13),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _seumurHidup = value ?? false;
                        if (_seumurHidup) _estimasiBebas = null;
                      });
                    },
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ),
                _buildDateField(
                  label: 'Estimasi Tanggal Bebas',
                  value: _estimasiBebas,
                  onTap: _pilihTanggalBebas,
                  enabled: !_seumurHidup && _tanggalMasuk != null,
                  hint: _seumurHidup
                      ? 'Tidak berlaku untuk seumur hidup'
                      : 'Wajib diisi',
                ),
                const SizedBox(height: 10),

                // 1. Dropdown Pilih Blok Tujuan
                FutureBuilder<List<Blok>>(
                  future: _blokController.muatSemuaBlok(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const LinearProgressIndicator();
                    }
                    if (snapshot.hasError) {
                      return Text(
                        'Gagal memuat daftar blok: ${snapshot.error}',
                      );
                    }
                    final listBlok = snapshot.data ?? [];
                    return DropdownButtonFormField<String>(
                      initialValue: _selectedBlokTujuan,
                      hint: const Text(
                        'Pilih Blok Tujuan',
                        style: TextStyle(fontSize: 13),
                      ),
                      isExpanded: true,
                      items: listBlok.map((b) {
                        final namaBlok = b.kode;
                        return DropdownMenuItem<String>(
                          value: namaBlok,
                          child: Text(
                            namaBlok,
                            style: const TextStyle(fontSize: 13),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedBlokTujuan = val;
                          _selectedSelTujuan = null; // Reset pilihan sel

                          final selectedBlokData = listBlok
                              .where((blok) => blok.kode == val)
                              .toList();
                          final jumlahSel = selectedBlokData.isEmpty
                              ? 0
                              : selectedBlokData.first.kapasitasSel;

                          final prefix = val ?? 'A';
                          _listSelTersedia = List.generate(jumlahSel, (i) {
                            final nomorSel = (i + 1).toString().padLeft(2, '0');
                            return '$prefix-$nomorSel';
                          });
                        });
                      },
                      decoration: const InputDecoration(
                        labelText: 'Pilih Blok',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),

                // 2. Dropdown Pilih Nomor Sel Berdasarkan Kapasitas Blok
                DropdownButtonFormField<String>(
                  initialValue: _selectedSelTujuan,
                  hint: const Text(
                    'Pilih Nomor Sel',
                    style: TextStyle(fontSize: 13),
                  ),
                  isExpanded: true,
                  items: _listSelTersedia.map((sel) {
                    return DropdownMenuItem<String>(
                      value: sel,
                      child: Text(
                        'Sel $sel',
                        style: const TextStyle(fontSize: 13),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedSelTujuan = val;
                    });
                  },
                  decoration: const InputDecoration(
                    labelText: 'Pilih Sel',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _keteranganInsidenController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Keterangan insiden (opsional)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _simpanNarapidanaBaru,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 38),
                  ),
                  child: const Text('Simpan narapidana'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _formDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.grey[200]!),
    );
  }

  Widget _buildInfoSipir(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: Color(0xFF101828),
          ),
        ),
      ],
    );
  }

  Widget _buildAbsenRow(Narapidana napi) {
    final name = napi.nama;
    final reg = napi.noRegistrasi;
    final sel = napi.selNomor;
    final status = napi.status;
    final statusColor = status == 'Sakit' || status == 'Perlu pemeriksaan'
        ? Colors.amber
        : status == 'Tidak Hadir'
        ? Colors.red
        : Colors.teal;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(
                '$reg · Sel $sel',
                style: TextStyle(color: Colors.grey[600], fontSize: 11),
              ),
            ],
          ),
          PopupMenuButton<String>(
            onSelected: (value) => _ubahStatusNapi(napi, value),
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'Aktif', child: Text('Hadir / Aktif')),
              PopupMenuItem(
                value: 'Perlu pemeriksaan',
                child: Text('Perlu Pemeriksaan'),
              ),
              PopupMenuItem(value: 'Sakit', child: Text('Sakit')),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: statusColor[50],
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    status,
                    style: TextStyle(
                      color: statusColor[800],
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                  Icon(
                    Icons.arrow_drop_down,
                    size: 16,
                    color: statusColor[800],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
