import 'package:flutter/material.dart';

import '../../controllers/dashboard_controller.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DashboardController _controller = DashboardController();
  late Future<Map<String, dynamic>> _statistikFuture;

  @override
  void initState() {
    super.initState();
    _statistikFuture = _controller.muatStatistikRiil();
  }

  void _refresh() {
    setState(() {
      _statistikFuture = _controller.muatStatistikRiil();
    });
  }

  int _readInt(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _statistikFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError && !snapshot.hasData) {
          return _buildLoadError();
        }
        if (!snapshot.hasData) {
          return _buildLoadingState();
        }

        final stats = snapshot.data!;
        final totalNapi = _readInt(stats['totalNapiAktif']);
        final totalKunjungan = _readInt(stats['kunjunganHariIni']);
        final petugasAktif = _readInt(stats['petugasBertugas']);
        final totalBlok = _readInt(stats['totalBlok']);
        final totalKapasitas = _readInt(stats['totalKapasitas']);

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = width >= 1050
                ? 4
                : width >= 640
                ? 2
                : 1;
            const spacing = 14.0;
            final cardWidth = (width - spacing * (columns - 1)) / columns;
            final overview = width >= 820
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 6,
                        child: _buildOccupancyPanel(
                          totalNapi: totalNapi,
                          totalKapasitas: totalKapasitas,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 5,
                        child: _buildDailyPanel(
                          petugasAktif: petugasAktif,
                          totalBlok: totalBlok,
                          totalKunjungan: totalKunjungan,
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      _buildOccupancyPanel(
                        totalNapi: totalNapi,
                        totalKapasitas: totalKapasitas,
                      ),
                      const SizedBox(height: 16),
                      _buildDailyPanel(
                        petugasAktif: petugasAktif,
                        totalBlok: totalBlok,
                        totalKunjungan: totalKunjungan,
                      ),
                    ],
                  );

            return SingleChildScrollView(
              padding: EdgeInsets.all(width < 600 ? 18 : 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPageHeader(snapshot.connectionState),
                  const SizedBox(height: 22),
                  _buildWelcomeBanner(totalNapi, totalBlok),
                  const SizedBox(height: 22),
                  Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      SizedBox(
                        width: cardWidth,
                        child: _buildMetricCard(
                          title: 'Narapidana aktif',
                          value: '$totalNapi',
                          subtitle: 'Sedang menjalani pembinaan',
                          icon: Icons.groups_rounded,
                          color: const Color(0xFF0F766E),
                          onTap: () => widget.onNavigate(1),
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _buildMetricCard(
                          title: 'Kunjungan aktif',
                          value: '$totalKunjungan',
                          subtitle: 'Perlu dipantau petugas',
                          icon: Icons.event_available_rounded,
                          color: const Color(0xFF2563EB),
                          onTap: () => widget.onNavigate(5),
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _buildMetricCard(
                          title: 'Petugas bertugas',
                          value: '$petugasAktif',
                          subtitle: 'Siap menjaga kegiatan lapas',
                          icon: Icons.badge_rounded,
                          color: const Color(0xFF7C3AED),
                          onTap: () => widget.onNavigate(3),
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _buildMetricCard(
                          title: 'Blok hunian',
                          value: '$totalBlok',
                          subtitle: 'Kelola blok dan penempatan sel',
                          icon: Icons.apartment_rounded,
                          color: const Color(0xFFEA580C),
                          onTap: () => widget.onNavigate(2),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  overview,
                  const SizedBox(height: 16),
                  _buildQuickActions(),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPageHeader(ConnectionState connectionState) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFF0F766E),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'SIMLAPAS  /  RINGKASAN',
                    style: TextStyle(
                      color: Colors.blueGrey[600],
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Dashboard',
                style: TextStyle(
                  color: Color(0xFF101828),
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                ),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          onPressed: connectionState == ConnectionState.waiting
              ? null
              : _refresh,
          tooltip: 'Muat ulang ringkasan',
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF0F766E),
          ),
          icon: connectionState == ConnectionState.waiting
              ? const SizedBox(
                  width: 19,
                  height: 19,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }

  Widget _buildWelcomeBanner(int totalNapi, int totalBlok) {
    final now = DateTime.now();
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF123C4A), Color(0xFF0F766E)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${now.day} ${months[now.month - 1]} ${now.year}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Pantau lapas,\nlebih mudah setiap hari.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '$totalNapi penghuni aktif  ·  $totalBlok blok hunian',
                        style: const TextStyle(
                          color: Color(0xFFD4F1EA),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.18)),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(19),
                    child: Image.asset(
                      'lib/gambar/LOGOSIMLAPAS.jpeg',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.shield_moon_rounded,
                        color: Color(0xFF0F766E),
                        size: 36,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: -34,
            top: -54,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withOpacity(0.08),
                  width: 24,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 142),
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE9EEF2)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x080D2438),
                blurRadius: 16,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFF667085),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(icon, color: color, size: 19),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                value,
                style: const TextStyle(
                  color: Color(0xFF101828),
                  fontSize: 27,
                  height: 1,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF98A2B3), fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOccupancyPanel({
    required int totalNapi,
    required int totalKapasitas,
  }) {
    final ratio = totalKapasitas > 0 ? totalNapi / totalKapasitas : 0.0;
    final percent = ratio * 100;
    final progress = ratio.clamp(0.0, 1.0).toDouble();
    final sisaKapasitas = (totalKapasitas - totalNapi).clamp(0, totalKapasitas);
    final statusColor = totalKapasitas == 0
        ? const Color(0xFF667085)
        : percent >= 100
        ? const Color(0xFFDC2626)
        : percent >= 85
        ? const Color(0xFFEA580C)
        : const Color(0xFF0F766E);
    final status = totalKapasitas == 0
        ? 'Kapasitas belum tersedia'
        : percent >= 100
        ? 'Melebihi kapasitas'
        : percent >= 85
        ? 'Hampir penuh'
        : 'Kapasitas terkendali';
    final keterangan = totalKapasitas == 0
        ? 'Tambahkan kapasitas blok untuk mulai memantau hunian.'
        : percent >= 100
        ? 'Jumlah penghuni telah mencapai atau melewati batas.'
        : '$sisaKapasitas tempat masih tersedia di seluruh blok.';

    return _panel(
      title: 'Okupansi hunian',
      subtitle: 'Perbandingan penghuni aktif dengan kapasitas blok',
      child: Row(
        children: [
          SizedBox(
            width: 104,
            height: 104,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 96,
                  height: 96,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 9,
                    strokeCap: StrokeCap.round,
                    backgroundColor: const Color(0xFFE7EFF0),
                    color: statusColor,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${percent.toStringAsFixed(0)}%',
                      style: const TextStyle(
                        color: Color(0xFF101828),
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      'terisi',
                      style: TextStyle(color: Color(0xFF98A2B3), fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 17),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$totalNapi',
                        style: const TextStyle(
                          color: Color(0xFF101828),
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextSpan(
                        text: ' / $totalKapasitas orang',
                        style: const TextStyle(
                          color: Color(0xFF667085),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  keterangan,
                  style: const TextStyle(
                    color: Color(0xFF667085),
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyPanel({
    required int petugasAktif,
    required int totalBlok,
    required int totalKunjungan,
  }) {
    return _panel(
      title: 'Kondisi lapas',
      subtitle: 'Aktivitas yang perlu diperhatikan',
      child: Column(
        children: [
          _buildDailyItem(
            icon: Icons.event_note_rounded,
            color: const Color(0xFF2563EB),
            label: 'Kunjungan belum selesai',
            value: '$totalKunjungan',
          ),
          const Divider(height: 24, color: Color(0xFFEEF1F4)),
          _buildDailyItem(
            icon: Icons.shield_outlined,
            color: const Color(0xFF7C3AED),
            label: 'Petugas sedang bertugas',
            value: '$petugasAktif',
          ),
          const Divider(height: 24, color: Color(0xFFEEF1F4)),
          _buildDailyItem(
            icon: Icons.apartment_rounded,
            color: const Color(0xFFEA580C),
            label: 'Blok hunian terdaftar',
            value: '$totalBlok',
          ),
        ],
      ),
    );
  }

  Widget _buildDailyItem({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color.withOpacity(0.09),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF667085),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF101828),
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return _panel(
      title: 'Akses cepat',
      subtitle: 'Langsung menuju menu pengelolaan',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _buildQuickAction(
            label: 'Data narapidana',
            icon: Icons.groups_rounded,
            onTap: () => widget.onNavigate(1),
          ),
          _buildQuickAction(
            label: 'Blok & sel',
            icon: Icons.grid_view_rounded,
            onTap: () => widget.onNavigate(2),
          ),
          _buildQuickAction(
            label: 'Jadwal kunjungan',
            icon: Icons.event_available_rounded,
            onTap: () => widget.onNavigate(5),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 17),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF0F766E),
        side: const BorderSide(color: Color(0xFFD7E7E5)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _panel({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE9EEF2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080D2438),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF101828),
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: Color(0xFF98A2B3), fontSize: 11),
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

  Widget _buildLoadError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: Color(0xFF98A2B3),
              size: 42,
            ),
            const SizedBox(height: 12),
            const Text(
              'Ringkasan belum dapat dimuat',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 6),
            const Text(
              'Coba muat ulang untuk melihat informasi terbaru.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF667085), fontSize: 13),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba lagi'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE9EEF2)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insights_rounded, color: Color(0xFF0F766E), size: 20),
            SizedBox(width: 10),
            Flexible(
              child: Text(
                'Memuat ringkasan lapas...',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Color(0xFF667085),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
