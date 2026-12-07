import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:aplikasi_lapas/helpers/database_helper.dart';
import 'package:aplikasi_lapas/main.dart';
import 'package:aplikasi_lapas/controllers/laporan_controller.dart';
import 'package:aplikasi_lapas/controllers/kunjungan_controller.dart';
import 'package:aplikasi_lapas/controllers/narapidana_controller.dart';
import 'package:aplikasi_lapas/model/narapidana.dart';
import 'package:aplikasi_lapas/model/petugas.dart';
import 'package:aplikasi_lapas/services/docx_report_exporter.dart';
import 'package:aplikasi_lapas/services/petugas_service.dart';
import 'package:aplikasi_lapas/ui/screen/block_sel_screen.dart';
import 'package:aplikasi_lapas/ui/screen/detail_narapidana_screen.dart';
import 'package:aplikasi_lapas/ui/screen/kunjungan_screen.dart';
import 'package:aplikasi_lapas/ui/screen/laporan_screen.dart';
import 'package:aplikasi_lapas/ui/screen/narapidana_screen.dart';
import 'package:aplikasi_lapas/ui/screen/operasional_sipir_screen.dart';
import 'package:aplikasi_lapas/ui/screen/petugas_screen.dart';
import 'package:aplikasi_lapas/ui/screen/persetujuan_screen.dart';

late Directory _testDatabaseDirectory;

Future<void> _ensureTestAdministrator() async {
  if (await DatabaseHelper.instance.canSetupInitialAdministrator()) {
    await DatabaseHelper.instance.setupInitialAdministrator(
      nama: 'Admin Uji',
      nip: 'ADMIN-UJI',
      password: 'password',
    );
  }
}

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final originalDirectory = Directory.current;
    _testDatabaseDirectory = await Directory.systemTemp.createTemp(
      'simlapas_widget_test_',
    );
    try {
      Directory.current = _testDatabaseDirectory;
      final legacyDatabase = await openDatabase(
        path.join(await getDatabasesPath(), 'simlapas.db'),
        version: 2,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE users (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              nama TEXT NOT NULL,
              nip TEXT NOT NULL UNIQUE,
              password TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE narapidana (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              no_reg TEXT UNIQUE NOT NULL,
              nama TEXT NOT NULL,
              blok TEXT NOT NULL,
              sel TEXT NOT NULL,
              tanggal_masuk TEXT NOT NULL,
              estimasi_bebas TEXT NOT NULL,
              status TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE insiden (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              no_reg TEXT NOT NULL,
              nama_napi TEXT NOT NULL,
              nip_petugas TEXT NOT NULL,
              keterangan TEXT NOT NULL,
              tanggal TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE blok (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              nama_blok TEXT UNIQUE NOT NULL,
              kapasitas_sel INTEGER NOT NULL,
              maks_penghuni INTEGER NOT NULL,
              tingkat_keamanan TEXT NOT NULL
            )
          ''');
        },
      );
      await legacyDatabase.close();
      await DatabaseHelper.instance.registerUser(
        nama: 'Dina Pratama',
        nip: '12345',
        password: 'password',
        role: 'Kepala Lapas',
      );
      expect(
        (await DatabaseHelper.instance.loginUser(
          'Dina Pratama',
          'password',
        ))?['nama'],
        'Dina Pratama',
      );
    } finally {
      Directory.current = originalDirectory;
    }
  });

  tearDownAll(() async {
    await DatabaseHelper.instance.close();
    await _testDatabaseDirectory.delete(recursive: true);
  });

  test('administrator is a distinct one-time account role', () async {
    expect(
      await DatabaseHelper.instance.canSetupInitialAdministrator(),
      isTrue,
    );

    await DatabaseHelper.instance.setupInitialAdministrator(
      nama: 'Admin Uji',
      nip: 'ADMIN-UJI',
      password: 'password',
    );

    final adminMap = await DatabaseHelper.instance.loginUser(
      'ADMIN-UJI',
      'password',
    );
    expect(adminMap?['role'], 'Administrasi');
    expect(Petugas.fromMap(adminMap!) is Administrasi, isTrue);
    expect(
      await DatabaseHelper.instance.canSetupInitialAdministrator(),
      isFalse,
    );
    await expectLater(
      DatabaseHelper.instance.setupInitialAdministrator(
        nama: 'Admin Kedua',
        nip: 'ADMIN-KEDUA',
        password: 'password',
      ),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      DatabaseHelper.instance.registerUser(
        nama: 'Admin Publik',
        nip: 'ADMIN-PUBLIK',
        password: 'password',
        role: 'Administrasi',
      ),
      throwsA(isA<StateError>()),
    );
  });

  test('staff cannot delete petugas or manage visits', () async {
    final staffMap = (await DatabaseHelper.instance.loginUser(
      '12345',
      'password',
    ))!;
    final staff = Petugas.fromMap(staffMap);
    final adminId =
        (await DatabaseHelper.instance.loginUser(
              'ADMIN-UJI',
              'password',
            ))!['id']
            as int;

    await expectLater(
      PetugasService().hapusPetugas(adminId, pelaku: staff),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      KunjunganController().jadwalkanKunjungan(
        pelaku: staff,
        namaPengunjung: 'Pengunjung Uji',
        hubungan: 'Keluarga',
        noRegNapi: 'NAPI-UJI',
        namaNapi: 'Napi Uji',
        waktu: '10.00 WIB',
      ),
      throwsA(isA<StateError>()),
    );
  });

  testWidgets('login form is shown on launch', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Selamat datang kembali'), findsOneWidget);
    expect(find.text('NIP / Nama pengguna'), findsOneWidget);
    expect(find.text('Kata sandi'), findsOneWidget);
  });

  testWidgets('new account can be registered from the login screen', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.ensureVisible(find.text('Buat akun baru'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buat akun baru'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(2), 'Ayu Prameswari');
    await tester.enterText(find.byType(TextField).at(3), 'NIP-REG-001');
    await tester.enterText(find.byType(TextField).at(4), 'sandi-uji');
    await tester.tap(find.text('Daftar Akun'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    expect(find.text('✅ Akun berhasil dibuat! Silakan login.'), findsOneWidget);
    final user = await tester.runAsync(
      () => DatabaseHelper.instance.loginUser('NIP-REG-001', 'sandi-uji'),
    );
    expect(user?['nama'], 'Ayu Prameswari');
  });

  test('duplicate account NIP is rejected', () async {
    await expectLater(
      DatabaseHelper.instance.registerUser(
        nama: 'Nama Lain',
        nip: '12345',
        password: 'password-lain',
        role: 'Sipir',
      ),
      throwsA(isA<StateError>()),
    );
  });

  testWidgets('empty credentials are rejected', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(
      find.text('NIP/nama pengguna dan kata sandi wajib diisi.'),
      findsOneWidget,
    );
    expect(find.text('Selamat datang kembali'), findsOneWidget);
  });

  testWidgets('password visibility can be toggled', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).obscureText,
      isTrue,
    );
    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();

    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).obscureText,
      isFalse,
    );
  });

  test('Word report exporter creates a readable DOCX package', () {
    final bytes = DocxReportExporter().createReport(
      title: 'Laporan & Pengawasan',
      lapasName: 'Lapas <Utama>',
      address: 'Jl. Merdeka',
      reportDate: '2026-12-03',
      description: 'Ringkasan & kondisi lapas',
      notes: 'Catatan uji',
      activeInmates: 5,
      totalCapacity: 20,
      occupancy: '25%',
      staffOnDuty: 2,
      totalStaff: 4,
      releasedInmates: [
        {'nama': 'Napi Uji', 'noReg': 'REG-001', 'status': 'Bebas Bersyarat'},
      ],
    );

    final archive = ZipDecoder().decodeBytes(bytes);
    final document = archive.findFile('word/document.xml');
    expect(archive.findFile('[Content_Types].xml'), isNotNull);
    expect(document, isNotNull);
    final xml = utf8.decode(document!.readBytes()!);
    expect(xml, contains('Laporan &amp; Pengawasan'));
    expect(xml, contains('Lapas &lt;Utama&gt;'));
    expect(xml, contains('Ringkasan &amp; kondisi lapas'));
    expect(xml, contains('Narapidana aktif'));
    expect(xml, contains('Napi Uji'));
    expect(xml, contains('Bebas Bersyarat'));
    expect(RegExp('<w:tbl>').allMatches(xml), hasLength(2));
    expect(xml, contains('<w:tblHeader w:val="true"/>'));
  });

  testWidgets('report screen and metadata dialog fit a short window', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: LaporanScreen())),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Edit & unduh Word'));
    await tester.pumpAndSettle();
    expect(find.text('Edit laporan sebelum diunduh'), findsOneWidget);
    expect(find.text('Deskripsi laporan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login form fits a mobile viewport', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    expect(find.text('Selamat datang kembali'), findsOneWidget);
    final exception = tester.takeException();
    if (exception != null) debugPrint(exception.toString());
    if (exception != null) debugPrint(exception.toString());
    expect(exception, isNull, reason: '$exception');
  });

  testWidgets('valid login navigates to the main layout', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.enterText(find.byType(TextField).at(0), 'Dina Pratama');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.tap(find.text('Masuk'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan'), findsOneWidget);
    expect(find.text('Dina Pratama'), findsOneWidget);
  });

  testWidgets('dashboard fits a mobile viewport after login', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.enterText(find.byType(TextField).at(0), 'Dina Pratama');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.tap(find.text('Masuk'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('remisi and conditional-release actions are separate', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final mobileNoReg =
        'PERSETUJUAN-MOBILE-${DateTime.now().microsecondsSinceEpoch}';
    await tester.runAsync(
      () => DatabaseHelper.instance.insertNarapidana({
        'no_reg': mobileNoReg,
        'nama': 'Napi Persetujuan Mobile',
        'blok': 'Blok Uji',
        'sel': 'U-01',
        'tanggal_masuk': '2026-01-01',
        'estimasi_bebas': '2028-01-01',
        'status': 'Aktif',
      }),
    );
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: PersetujuanScreen())),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      final db = await DatabaseHelper.instance.database;
      await db.delete(
        'narapidana',
        where: 'no_reg = ?',
        whereArgs: [mobileNoReg],
      );
    });

    tester.view.physicalSize = const Size(1800, 1000);

    final suffix = DateTime.now().microsecondsSinceEpoch.toString();
    final noReg = 'PERSETUJUAN-$suffix';
    await tester.runAsync(
      () => DatabaseHelper.instance.insertNarapidana({
        'no_reg': noReg,
        'nama': 'Napi Persetujuan',
        'blok': 'Blok Uji',
        'sel': 'U-01',
        'tanggal_masuk': '2026-01-01',
        'estimasi_bebas': '2028-01-01',
        'status': 'Aktif',
      }),
    );

    try {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: PersetujuanScreen())),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();

      expect(find.text('Setujui Remisi'), findsOneWidget);
      expect(find.text('Setujui Pembebasan Bersyarat'), findsNothing);

      await tester.enterText(find.widgetWithText(TextField, 'Hari'), '10');
      await tester.enterText(find.widgetWithText(TextField, 'Bulan'), '2');
      await tester.enterText(find.widgetWithText(TextField, 'Tahun'), '1');
      await tester.tap(find.text('Setujui Remisi'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.pump();

      final napiSetelahRemisi = await tester.runAsync(() async {
        final rows = await DatabaseHelper.instance.getAllNarapidana();
        return rows.singleWhere((row) => row['no_reg'] == noReg);
      });
      expect(napiSetelahRemisi?['estimasi_bebas'], '2026-10-22');

      await tester.tap(find.text('Pembebasan Bersyarat (1)'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.pump();
      expect(find.text('Setujui Pembebasan Bersyarat'), findsOneWidget);
      expect(find.text('Setujui Remisi'), findsNothing);

      await tester.tap(find.text('Setujui Pembebasan Bersyarat'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.pump();

      final savedNapi = await tester.runAsync(() async {
        final rows = await DatabaseHelper.instance.getAllNarapidana();
        return rows.singleWhere((row) => row['no_reg'] == noReg);
      });
      expect(savedNapi?['status'], 'Bebas Bersyarat');
      final reportStats = await tester.runAsync(
        () => LaporanController().muatRingkasanLaporan(),
      );
      expect(reportStats?['totalNapiDibebaskan'], 1);
      final daftarDibebaskan =
          reportStats?['daftarNapiDibebaskan'] as List<Map<String, Object?>>?;
      expect(daftarDibebaskan?.single['nama'], 'Napi Persetujuan');

      final laporan = await tester.runAsync(
        () => LaporanController().buatLaporanResmi(),
      );
      expect(laporan, contains('Narapidana dibebaskan: 1 orang.'));

      await tester.tap(find.byTooltip('refresh'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.pump();
      expect(
        find.text(
          'Tidak ada narapidana aktif untuk usulan pembebasan bersyarat.',
        ),
        findsOneWidget,
      );
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        final db = await DatabaseHelper.instance.database;
        await db.delete('narapidana', where: 'no_reg = ?', whereArgs: [noReg]);
      });
    }
  });

  test('database supports prisoner, block, and incident records', () async {
    final db = await DatabaseHelper.instance.database;
    final suffix = DateTime.now().microsecondsSinceEpoch.toString();
    final noReg = 'TEST-$suffix';
    final namaBlok = 'Blok TEST-$suffix';

    try {
      await DatabaseHelper.instance.insertNarapidanaWithInsiden(
        {
          'no_reg': noReg,
          'nama': 'Napi Uji',
          'blok': namaBlok,
          'sel': 'T-01',
          'tanggal_masuk': '2026-01-01',
          'estimasi_bebas': '2027-01-01',
          'status': 'Aktif',
        },
        insiden: {
          'no_reg': noReg,
          'nama_napi': 'Napi Uji',
          'nip_petugas': 'SIPIR-UJI',
          'keterangan': 'Catatan uji',
          'tanggal': '2026-01-02',
        },
      );
      final napi = (await DatabaseHelper.instance.getNarapidanaByBlok(
        namaBlok,
      )).single;
      expect(napi['no_reg'], noReg);

      await DatabaseHelper.instance.insertBlok({
        'nama_blok': namaBlok,
        'kapasitas_sel': 8,
        'maks_penghuni': 48,
        'tingkat_keamanan': 'Menengah',
      });
      expect(await DatabaseHelper.instance.getJumlahNapiByBlok(namaBlok), 1);
      expect(
        (await DatabaseHelper.instance.getInsidenByNapi(
          noReg,
        )).single['keterangan'],
        'Catatan uji',
      );
    } finally {
      await db.delete('insiden', where: 'no_reg = ?', whereArgs: [noReg]);
      await db.delete('narapidana', where: 'no_reg = ?', whereArgs: [noReg]);
      await db.delete('blok', where: 'nama_blok = ?', whereArgs: [namaBlok]);
    }
  });

  test(
    'prisoner controller registers through service and repository',
    () async {
      final db = await DatabaseHelper.instance.database;
      final suffix = DateTime.now().microsecondsSinceEpoch.toString();
      final noReg = 'LAYER-$suffix';
      final noRegSeumurHidup = 'LAYER-LIFE-$suffix';
      final namaBlok = 'Blok LAYER-$suffix';
      final estimasiBebas = DateTime(2027, 1, 1);

      try {
        await DatabaseHelper.instance.insertBlok({
          'nama_blok': namaBlok,
          'kapasitas_sel': 2,
          'maks_penghuni': 12,
          'tingkat_keamanan': 'Menengah',
        });

        final controller = NarapidanaController();
        expect(
          await controller.daftarkanNarapidana(
            nama: 'Narapidana Layer',
            noReg: noReg,
            blokNama: namaBlok,
            selNomor: '$namaBlok-01',
            tanggalMasuk: DateTime(2025, 1, 1),
            estimasiBebas: estimasiBebas,
          ),
          isTrue,
        );

        final napi = (await controller.muatNarapidanaByBlok(namaBlok)).single;
        expect(napi.noRegistrasi, noReg);
        expect(napi.estimasiBebas, estimasiBebas);

        await controller.daftarkanNarapidana(
          nama: 'Narapidana Seumur Hidup',
          noReg: noRegSeumurHidup,
          blokNama: namaBlok,
          selNomor: '$namaBlok-02',
          tanggalMasuk: DateTime(2025, 1, 1),
          estimasiBebas: null,
        );
        final napiSeumurHidup = (await controller.muatSemuaNarapidana())
            .singleWhere((item) => item.noRegistrasi == noRegSeumurHidup);
        expect(napiSeumurHidup.estimasiBebas, isNull);
        expect(napiSeumurHidup.estimasiBebasLabel, 'Seumur hidup');
      } finally {
        await db.delete('narapidana', where: 'no_reg = ?', whereArgs: [noReg]);
        await db.delete(
          'narapidana',
          where: 'no_reg = ?',
          whereArgs: [noRegSeumurHidup],
        );
        await db.delete('blok', where: 'nama_blok = ?', whereArgs: [namaBlok]);
      }
    },
  );

  testWidgets('editing prisoner keeps its block and cell selected', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final suffix = DateTime.now().microsecondsSinceEpoch.toString();
    final namaBlok = 'Blok Edit-$suffix';
    final noReg = 'EDIT-$suffix';
    final sel = '$namaBlok-02';

    try {
      await tester.runAsync(() async {
        await DatabaseHelper.instance.insertBlok({
          'nama_blok': namaBlok,
          'kapasitas_sel': 3,
          'maks_penghuni': 12,
          'tingkat_keamanan': 'Menengah',
        });
        await DatabaseHelper.instance.insertNarapidana({
          'no_reg': noReg,
          'nama': 'Nama Sebelum Edit',
          'blok': namaBlok,
          'sel': sel,
          'tanggal_masuk': '2026-01-01',
          'estimasi_bebas': '2028-01-01',
          'status': 'Aktif',
        });
        await DatabaseHelper.instance.insertInsiden({
          'no_reg': noReg,
          'nama_napi': 'Nama Sebelum Edit',
          'nip_petugas': 'SIPIR-LAMA',
          'keterangan': 'Insiden sebelum edit',
          'tanggal': '2026-01-02',
        });
      });

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: NarapidanaScreen())),
      );
      expect(find.text('Tambah Narapidana'), findsNothing);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      await tester.tap(find.byTooltip('Edit').first);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();

      final dropdowns = tester.widgetList<DropdownButtonFormField<String>>(
        find.byType(DropdownButtonFormField<String>),
      );
      expect(dropdowns.first.initialValue, namaBlok);
      expect(dropdowns.last.initialValue, sel);
      expect(find.text('Insiden sebelum edit'), findsOneWidget);
      await tester.tap(find.text('Edit catatan ini'));
      await tester.pump();

      await tester.enterText(find.byType(TextField).first, 'Nama Setelah Edit');
      await tester.enterText(
        find.byType(TextField).last,
        'Insiden diperbarui saat edit',
      );
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();

      final updated = await tester.runAsync(
        () => DatabaseHelper.instance.getNarapidanaByBlok(namaBlok),
      );
      expect(updated?.single['nama'], 'Nama Setelah Edit');
      expect(updated?.single['sel'], sel);
      final incidents = await tester.runAsync(
        () => DatabaseHelper.instance.getInsidenByNapi(noReg),
      );
      expect(incidents?.length, 1);
      expect(incidents?.single['keterangan'], 'Insiden diperbarui saat edit');
      expect(incidents?.single['nip_petugas'], 'SIPIR-LAMA');
      expect(incidents?.single['tanggal'], '2026-01-02');
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        final db = await DatabaseHelper.instance.database;
        await db.delete('insiden', where: 'no_reg = ?', whereArgs: [noReg]);
        await db.delete('narapidana', where: 'no_reg = ?', whereArgs: [noReg]);
        await db.delete('blok', where: 'nama_blok = ?', whereArgs: [namaBlok]);
      });
    }
  });

  testWidgets('management screens render without mobile layout errors', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> pumpScreen(Widget screen) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: screen)));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      final exception = tester.takeException();
      if (exception != null) debugPrint(exception.toString());
      if (exception != null) debugPrint(exception.toString());
      expect(exception, isNull, reason: '${screen.runtimeType}: $exception');
    }

    await pumpScreen(
      const OperasionalSipirScreen(
        loggedInUser: {
          'nama': 'Sipir Uji',
          'nip': 'SIPIR-UJI',
          'blok': 'Blok A',
        },
      ),
    );
    await pumpScreen(const NarapidanaScreen());
    await pumpScreen(const BlokSelScreen());
    await pumpScreen(
      DetailNarapidanaScreen(
        narapidana: Narapidana(
          nik: 'TEST-DETAIL',
          nama: 'Nama Narapidana Uji',
          noRegistrasi: 'TEST-DETAIL',
          status: 'Aktif',
          tanggalMasuk: DateTime(2024, 1, 1),
          estimasiBebas: DateTime(2026, 1, 1),
          blok: 'Blok A',
          selNomor: 'A-01',
        ),
      ),
    );
  });

  testWidgets(
    'kunjungan screen fits a mobile viewport with a scheduled visit',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.runAsync(_ensureTestAdministrator);
      final id = (await tester.runAsync(
        () => DatabaseHelper.instance.insertKunjungan({
          'nama_pengunjung': 'Pengunjung Uji',
          'hubungan': 'Keluarga',
          'no_reg_napi': 'KUNJUNGAN-UJI',
          'nama_napi': 'Napi Uji',
          'waktu': '10.00 - 10.30 WIB',
          'status': 'Terjadwal',
        }),
      ))!;
      final staffUser = (await tester.runAsync(
        () => DatabaseHelper.instance.loginUser('12345', 'password'),
      ))!;
      final adminUser = (await tester.runAsync(
        () => DatabaseHelper.instance.loginUser('ADMIN-UJI', 'password'),
      ))!;

      try {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: KunjunganScreen(loggedInUser: staffUser)),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();

        expect(find.textContaining('Pengunjung Uji'), findsOneWidget);
        expect(find.text('Jadwalkan Kunjungan'), findsNothing);
        expect(find.byType(PopupMenuButton<String>), findsNothing);
        final exception = tester.takeException();
        expect(exception, isNull);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: KunjunganScreen(loggedInUser: adminUser)),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
        expect(find.text('Jadwalkan Kunjungan'), findsOneWidget);
        expect(find.byType(PopupMenuButton<String>), findsOneWidget);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(
          () => DatabaseHelper.instance.deleteKunjungan(id),
        );
      }
    },
  );

  testWidgets('petugas screen loads typed petugas data', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.runAsync(_ensureTestAdministrator);
    final staffUser = (await tester.runAsync(
      () => DatabaseHelper.instance.loginUser('12345', 'password'),
    ))!;
    final adminId =
        (await tester.runAsync(
              () => DatabaseHelper.instance.loginUser('ADMIN-UJI', 'password'),
            ))!['id']
            as int;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PetugasScreen(loggedInUser: staffUser)),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    expect(find.text('Dina Pratama'), findsOneWidget);
    expect(find.byKey(ValueKey('hapus-petugas-$adminId')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('petugas can be removed after confirmation', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = (await tester.runAsync(() => DatabaseHelper.instance.database))!;
    final suffix = DateTime.now().microsecondsSinceEpoch.toString();
    final id = (await tester.runAsync(
      () => DatabaseHelper.instance.registerUser(
        nama: 'Petugas Hapus Uji',
        nip: 'HAPUS-$suffix',
        password: 'password',
        role: 'Sipir',
        blok: '-',
      ),
    ))!;
    await tester.runAsync(_ensureTestAdministrator);
    final adminUser = (await tester.runAsync(
      () => DatabaseHelper.instance.loginUser('ADMIN-UJI', 'password'),
    ))!;

    try {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: PetugasScreen(loggedInUser: adminUser)),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();

      final deleteButton = find.byKey(ValueKey('hapus-petugas-$id'));
      expect(deleteButton, findsOneWidget);
      await tester.tap(deleteButton);
      await tester.pump();
      expect(find.text('Hapus data petugas?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.pump();

      final deletedRows = await tester.runAsync(
        () => db.query('users', where: 'id = ?', whereArgs: [id]),
      );
      expect(deletedRows, isEmpty);
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(
        () => db.delete('users', where: 'id = ?', whereArgs: [id]),
      );
    }
  });

  testWidgets('administrator deleting their own account returns to login', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.runAsync(_ensureTestAdministrator);
    final adminUser = (await tester.runAsync(
      () => DatabaseHelper.instance.loginUser('ADMIN-UJI', 'password'),
    ))!;
    final adminId = adminUser['id'] as int;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PetugasScreen(loggedInUser: adminUser)),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    await tester.tap(find.byKey(ValueKey('hapus-petugas-$adminId')));
    await tester.pump();
    expect(find.text('Hapus akun Administrasi?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();

    expect(
      await tester.runAsync(() => DatabaseHelper.instance.getUserById(adminId)),
      isNull,
    );
    await tester.pumpAndSettle();
    expect(find.text('Selamat datang kembali'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
