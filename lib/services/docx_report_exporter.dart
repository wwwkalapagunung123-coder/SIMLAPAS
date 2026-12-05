import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

class DocxReportExporter {
  Uint8List createReport({
    required String title,
    required String lapasName,
    required String address,
    required String reportDate,
    required String description,
    required String notes,
    required int activeInmates,
    required int totalCapacity,
    required String occupancy,
    required int staffOnDuty,
    required int totalStaff,
    required List<Map<String, Object?>> releasedInmates,
  }) {
    final body = StringBuffer()
      ..write(
        _paragraph(
          title,
          bold: true,
          fontSize: 36,
          color: '0F766E',
          alignment: 'center',
        ),
      )
      ..write(
        _paragraph(lapasName, bold: true, fontSize: 28, alignment: 'center'),
      )
      ..write(_paragraph(address, alignment: 'center'))
      ..write(
        _paragraph(
          'Tanggal laporan: $reportDate',
          alignment: 'center',
          color: '667085',
        ),
      );

    body.write(_sectionHeading('DESKRIPSI LAPORAN'));
    body.write(
      _paragraphs(
        description.trim().isEmpty
            ? 'Tidak ada deskripsi untuk laporan ini.'
            : description.trim(),
      ),
    );

    body
      ..write(_sectionHeading('RINGKASAN OPERASIONAL'))
      ..write(
        _table(
          const ['Indikator', 'Keterangan'],
          [
            ['Narapidana aktif', '$activeInmates orang'],
            ['Kapasitas hunian', '$totalCapacity tempat'],
            ['Tingkat okupansi', occupancy],
            ['Petugas bertugas', '$staffOnDuty dari $totalStaff orang'],
            ['Narapidana dibebaskan', '${releasedInmates.length} orang'],
          ],
          const [6000, 3026],
        ),
      )
      ..write(_sectionHeading('DAFTAR NARAPIDANA YANG TELAH DIBEBASKAN'))
      ..write(
        _table(
          const ['No.', 'Nama narapidana', 'No. registrasi', 'Status'],
          releasedInmates.isEmpty
              ? [
                  ['-', 'Belum ada data narapidana yang dibebaskan.', '-', '-'],
                ]
              : [
                  for (var index = 0; index < releasedInmates.length; index++)
                    [
                      '${index + 1}',
                      '${releasedInmates[index]['nama'] ?? '-'}',
                      '${releasedInmates[index]['noReg'] ?? '-'}',
                      '${releasedInmates[index]['status'] ?? '-'}',
                    ],
                ],
          const [600, 3026, 2500, 2900],
        ),
      );

    if (notes.trim().isNotEmpty) {
      body
        ..write(_sectionHeading('CATATAN'))
        ..write(_paragraphs(notes.trim()));
    }

    final archive = Archive()
      ..addFile(
        ArchiveFile.bytes(
          '[Content_Types].xml',
          utf8.encode('''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
</Types>'''),
        ),
      )
      ..addFile(
        ArchiveFile.bytes(
          '_rels/.rels',
          utf8.encode('''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>'''),
        ),
      )
      ..addFile(
        ArchiveFile.bytes(
          'word/document.xml',
          utf8.encode('''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>$body
    <w:sectPr>
      <w:pgSz w:w="11906" w:h="16838"/>
      <w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440"/>
    </w:sectPr>
  </w:body>
</w:document>'''),
        ),
      );

    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  String _paragraph(
    String text, {
    bool bold = false,
    int? fontSize,
    String? alignment,
    String? color,
    bool sectionHeading = false,
  }) {
    final paragraphProperties = StringBuffer('<w:pPr>')
      ..write('<w:spacing w:after="140"/>')
      ..write('<w:keepLines/>');
    if (alignment != null) {
      paragraphProperties.write('<w:jc w:val="$alignment"/>');
    }
    if (sectionHeading) {
      paragraphProperties.write(
        '<w:pBdr><w:bottom w:val="single" w:sz="8" w:space="4" w:color="0F766E"/></w:pBdr>',
      );
    }
    paragraphProperties.write('</w:pPr>');
    final runProperties = [
      if (bold) '<w:b/>',
      if (fontSize != null) '<w:sz w:val="$fontSize"/>',
      if (color != null) '<w:color w:val="$color"/>',
    ].join();

    return '<w:p>$paragraphProperties<w:r><w:rPr>$runProperties</w:rPr><w:t xml:space="preserve">${_escapeXml(text)}</w:t></w:r></w:p>';
  }

  String _paragraphs(String text) =>
      text.split('\n').map((line) => _paragraph(line)).join();

  String _sectionHeading(String text) => _paragraph(
    text,
    bold: true,
    fontSize: 24,
    color: '0F766E',
    sectionHeading: true,
  );

  String _table(
    List<String> headers,
    List<List<String>> rows,
    List<int> columnWidths,
  ) {
    final grid = columnWidths
        .map((width) => '<w:gridCol w:w="$width"/>')
        .join();
    final tableRows = [
      _tableRow(headers, columnWidths, isHeader: true),
      for (var index = 0; index < rows.length; index++)
        _tableRow(rows[index], columnWidths, isAlternate: index.isOdd),
    ].join();
    const border =
        '<w:top w:val="single" w:sz="4" w:color="D0D5DD"/>'
        '<w:left w:val="single" w:sz="4" w:color="D0D5DD"/>'
        '<w:bottom w:val="single" w:sz="4" w:color="D0D5DD"/>'
        '<w:right w:val="single" w:sz="4" w:color="D0D5DD"/>'
        '<w:insideH w:val="single" w:sz="4" w:color="D0D5DD"/>'
        '<w:insideV w:val="single" w:sz="4" w:color="D0D5DD"/>';

    return '<w:tbl><w:tblPr><w:tblW w:w="9026" w:type="dxa"/>'
        '<w:tblBorders>$border</w:tblBorders><w:tblLayout w:type="fixed"/>'
        '<w:tblCellMar><w:top w:w="100" w:type="dxa"/>'
        '<w:left w:w="100" w:type="dxa"/><w:bottom w:w="100" w:type="dxa"/>'
        '<w:right w:w="100" w:type="dxa"/></w:tblCellMar></w:tblPr>'
        '<w:tblGrid>$grid</w:tblGrid>$tableRows</w:tbl>';
  }

  String _tableRow(
    List<String> values,
    List<int> columnWidths, {
    bool isHeader = false,
    bool isAlternate = false,
  }) {
    final cells = [
      for (var index = 0; index < values.length; index++)
        '<w:tc><w:tcPr><w:tcW w:w="${columnWidths[index]}" w:type="dxa"/>'
            '${isHeader
                ? '<w:shd w:fill="0F766E"/>'
                : isAlternate
                ? '<w:shd w:fill="F2F8F7"/>'
                : ''}'
            '<w:vAlign w:val="center"/></w:tcPr><w:p><w:pPr>'
            '<w:spacing w:after="0"/>'
            '</w:pPr><w:r><w:rPr>${isHeader ? '<w:b/><w:color w:val="FFFFFF"/>' : ''}'
            '<w:sz w:val="20"/></w:rPr><w:t xml:space="preserve">'
            '${_escapeXml(values[index])}</w:t></w:r></w:p></w:tc>',
    ].join();
    final header = isHeader
        ? '<w:trPr><w:tblHeader w:val="true"/></w:trPr>'
        : '';
    return '<w:tr>$header$cells</w:tr>';
  }

  String _escapeXml(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');
}
