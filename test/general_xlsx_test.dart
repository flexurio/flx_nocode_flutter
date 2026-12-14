import 'package:excel_plus/excel_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flx_nocode_flutter/src/app/util/general_xlsx.dart';

void main() {
  List<String> readHeaderRow(List<int> bytes) {
    final excel = Excel.decodeBytes(bytes);
    final sheet = excel['Sheet1'];
    return sheet.rows.first.map((cell) => cell?.value.toString() ?? '').toList();
  }

  final sampleData = [
    {
      'document_number': '001/CC/I/2026',
      'submission_date': '2026-01-02',
      'status': 'Closed',
    },
  ];
  final sampleFields = ['document_number', 'submission_date', 'status'];

  group('generalXlsxNoCode customHeaders', () {
    test('falls back to uppercase field names when customHeaders is omitted',
        () {
      final bytes = generalXlsxNoCode(null, sampleData, sampleFields);
      expect(
        readHeaderRow(bytes),
        ['DOCUMENT NUMBER', 'SUBMISSION DATE', 'STATUS'],
      );
    });

    test('uses full customHeaders when provided', () {
      final bytes = generalXlsxNoCode(
        null,
        sampleData,
        sampleFields,
        customHeaders: [
          'No. Document',
          'Tanggal Diajukan (dd mm yyyy)',
          'Status',
        ],
      );
      expect(
        readHeaderRow(bytes),
        ['No. Document', 'Tanggal Diajukan (dd mm yyyy)', 'Status'],
      );
    });

    test('falls back to uppercase field name for empty or whitespace entries',
        () {
      final bytes = generalXlsxNoCode(
        null,
        sampleData,
        sampleFields,
        customHeaders: ['No. Document', '   ', ''],
      );
      expect(
        readHeaderRow(bytes),
        ['No. Document', 'SUBMISSION DATE', 'STATUS'],
      );
    });

    test('handles customHeaders shorter than fields', () {
      final bytes = generalXlsxNoCode(
        null,
        sampleData,
        sampleFields,
        customHeaders: ['No. Document'],
      );
      expect(
        readHeaderRow(bytes),
        ['No. Document', 'SUBMISSION DATE', 'STATUS'],
      );
    });

    test('handles customHeaders longer than fields', () {
      final bytes = generalXlsxNoCode(
        null,
        sampleData,
        sampleFields,
        customHeaders: [
          'No. Document',
          'Tanggal Diajukan',
          'Status',
          'Extra Ignored Column',
        ],
      );
      expect(
        readHeaderRow(bytes),
        ['No. Document', 'Tanggal Diajukan', 'Status'],
      );
    });
  });
}
