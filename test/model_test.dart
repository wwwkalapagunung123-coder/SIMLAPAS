import 'package:aplikasi_lapas/model/narapidana.dart';
import 'package:aplikasi_lapas/model/kepala_sipir.dart';
import 'package:aplikasi_lapas/model/block.dart';
import 'package:aplikasi_lapas/model/kunjungan.dart';
import 'package:aplikasi_lapas/model/petugas.dart';
import 'package:aplikasi_lapas/model/sel.dart';
import 'package:aplikasi_lapas/model/vonis.dart';
import 'package:aplikasi_lapas/repositories/narapidana_repository.dart';
import 'package:flutter_test/flutter_test.dart';

Narapidana _narapidana(String noReg) => Narapidana(
  nik: noReg,
  nama: 'Narapidana Uji',
  noRegistrasi: noReg,
  status: 'Aktif',
  blok: 'Blok Uji',
  selNomor: 'Sel Uji',
  tanggalMasuk: DateTime(2024, 1, 1),
  estimasiBebas: DateTime(2026, 1, 1),
);

void main() {
  test('petugas mapping does not invent fields absent from the database', () {
    final sipir = Petugas.fromMap({
      'id': 1,
      'nama': 'Petugas Uji',
      'nip': 'NIP-UJI',
      'role': 'Sipir',
      'blok': '-',
    });
    final kepalaLapas =
        Petugas.fromMap({
              'nama': 'Kepala Uji',
              'nip': 'NIP-KEPALA-UJI',
              'role': 'Kepala Lapas',
            })
            as KepalaLapas;

    expect(sipir.shift, isNull);
    expect(kepalaLapas.shift, isNull);
    expect(kepalaLapas.periodeJabatan, isNull);
    expect(kepalaLapas.unitKerja, isNull);
  });

  test('petugas mapping rejects missing required database fields', () {
    expect(
      () => Petugas.fromMap({'nama': 'Petugas Uji', 'nip': 'NIP-UJI'}),
      throwsFormatException,
    );
  });

  test('database model mapping rejects missing block and prisoner data', () {
    expect(() => Blok.fromMap({}), throwsFormatException);
    expect(
      () => Narapidana.fromMap({
        'no_reg': 'REG-UJI',
        'nama': 'Narapidana Uji',
        'sel': 'Uji-01',
        'tanggal_masuk': '2024-01-01',
        'status': 'Aktif',
      }),
      throwsFormatException,
    );
  });

  test('incident cannot be saved without the recording officer NIP', () async {
    final napi = _narapidana('REG-INSIDEN');

    await expectLater(
      NarapidanaRepository().insertNarapidanaWithInsiden(
        napi,
        keteranganInsiden: 'Catatan uji',
      ),
      throwsArgumentError,
    );
  });

  test('sel keeps its occupant list encapsulated', () {
    final sel = Sel(nomor: 'A-01', kapasitas: 2);

    expect(
      () => sel.penghuni.add(_narapidana('REG-1')),
      throwsUnsupportedError,
    );
  });

  test('moving a prisoner keeps both cell references in sync', () {
    final selLama = Sel(nomor: 'A-01', kapasitas: 2);
    final selBaru = Sel(nomor: 'A-02', kapasitas: 2);
    final napi = _narapidana('REG-1');

    expect(selLama.masukkan(napi), isTrue);
    expect(selBaru.masukkan(napi), isTrue);

    expect(selLama.penghuni, isEmpty);
    expect(selBaru.penghuni, contains(napi));
    expect(napi.sel, same(selBaru));
    expect(napi.selNomor, 'A-02');
  });

  test('a full target cell rejects a move without changing the old cell', () {
    final selLama = Sel(nomor: 'A-01', kapasitas: 2);
    final selPenuh = Sel(nomor: 'A-02', kapasitas: 1);
    final napi = _narapidana('REG-1');
    final penghuniSelPenuh = _narapidana('REG-2');

    expect(selLama.masukkan(napi), isTrue);
    expect(selPenuh.masukkan(penghuniSelPenuh), isTrue);

    expect(napi.pindahSel(selPenuh), isFalse);
    expect(selLama.penghuni, contains(napi));
    expect(napi.sel, same(selLama));
  });

  test('removing a prisoner clears its cell reference', () {
    final sel = Sel(nomor: 'A-01', kapasitas: 2);
    final napi = _narapidana('REG-1');
    sel.masukkan(napi);

    sel.keluarkan(napi);

    expect(sel.penghuni, isEmpty);
    expect(napi.sel, isNull);
    expect(napi.selNomor, isEmpty);
  });

  test(
    'life sentence has no estimated release date when saved and restored',
    () {
      final napi = Narapidana(
        nik: 'REG-LIFE',
        nama: 'Narapidana Seumur Hidup',
        noRegistrasi: 'REG-LIFE',
        status: 'Aktif',
        blok: 'Blok Uji',
        selNomor: 'Sel Uji',
        tanggalMasuk: DateTime(2024, 1, 1),
        estimasiBebas: null,
      );

      final restored = Narapidana.fromMap(napi.toMap());

      expect(restored.estimasiBebas, isNull);
      expect(restored.estimasiBebasLabel, 'Seumur hidup');
      expect(restored.sisaMasaTahanan(), isNull);
    },
  );

  test('remission subtracts calendar months and clamps month-end dates', () {
    final napi = Narapidana(
      nik: 'REG-REMISI',
      nama: 'Narapidana Remisi',
      noRegistrasi: 'REG-REMISI',
      status: 'Aktif',
      tanggalMasuk: DateTime(2024, 1, 1),
      estimasiBebas: DateTime(2026, 3, 31),
    );

    napi.potongMasaTahanan(MasaRemisi(bulan: 1));

    expect(napi.estimasiBebas, DateTime(2026, 2, 28));
  });

  test('remission combines days, months, and years', () {
    final tanggalBebas = DateTime(2028, 2, 29);

    expect(
      MasaRemisi(hari: 10).kurangiDari(tanggalBebas),
      DateTime(2028, 2, 19),
    );
    expect(
      MasaRemisi(tahun: 1).kurangiDari(tanggalBebas),
      DateTime(2027, 2, 28),
    );
    expect(
      MasaRemisi(
        tahun: 1,
        bulan: 2,
        hari: 10,
      ).kurangiDari(DateTime(2028, 1, 1)),
      DateTime(2026, 10, 22),
    );
    expect(
      MasaRemisi(tahun: 1, bulan: 2, hari: 10).label,
      '1 tahun 2 bulan 10 hari',
    );
  });
  test('vonis derives the release date and supports life sentences', () {
    final vonis = Vonis.dariRentang(
      noPerkara: 'PRK-1',
      tanggalMulai: DateTime(2024, 1, 1),
      tanggalBebas: DateTime(2024, 3, 1),
    );
    expect(vonis.lamaHukuman, 60);
    expect(vonis.tanggalBebas(), DateTime(2024, 3, 1));

    final seumurHidup = Vonis.dariRentang(
      noPerkara: 'PRK-2',
      tanggalMulai: DateTime(2024, 1, 1),
      tanggalBebas: null,
    );
    expect(seumurHidup.isSeumurHidup, isTrue);
    expect(seumurHidup.tanggalBebas(), isNull);
  });

  test('prisoner status changes only through ubahStatus', () {
    final napi = _narapidana('REG-STATUS');

    napi.ubahStatus('Bebas Bersyarat');

    expect(napi.status, 'Bebas Bersyarat');
    expect(() => napi.ubahStatus('  '), throwsArgumentError);
    expect(napi.vonis.tanggalBebas(), napi.estimasiBebas);
  });

  test('visit state changes only through its methods', () {
    final kunjungan = Kunjungan(
      namaPengunjung: 'Budi',
      hubungan: 'Kakak',
      noRegNarapidana: 'REG-1',
      namaNarapidana: 'Narapidana Uji',
      waktu: '2024-01-01 09:00',
    );

    kunjungan.mulai();
    expect(kunjungan.status, 'Berlangsung');
    expect(kunjungan.jadwalkan(''), isFalse);
    expect(kunjungan.waktu, '2024-01-01 09:00');
    kunjungan.selesaikan();
    expect(kunjungan.status, 'Selesai');
  });
}
