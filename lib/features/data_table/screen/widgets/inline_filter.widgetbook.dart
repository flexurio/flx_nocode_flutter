import 'package:flx_nocode_flutter/features/data_table/screen/widgets/inline_filter.dart';
import 'package:flx_nocode_flutter/features/field/models/field.dart';
import 'package:flutter/material.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

@widgetbook.UseCase(
  name: 'Year Month (Clearable)',
  type: InlineFilter,
)
Widget inlineFilterYearMonthClearable(BuildContext context) {
  return Padding(
    padding: const EdgeInsets.all(16),
    child: InlineFilter(
      field: EntityField(
        reference: 'period',
        label: 'Periode',
        type: 'date',
      ),
      initialValue: '2026-12',
      config: const {
        'reference': 'period',
        'label': 'Periode',
        'type': 'date',
        'mode': 'year_month',
        'format': 'yyyy-MM',
        'clearable': true,
        'width': 220,
      },
      onChanged: (_) {},
    ),
  );
}

@widgetbook.UseCase(
  name: 'Text Input (Clearable)',
  type: InlineFilter,
)
Widget inlineFilterTextClearable(BuildContext context) {
  return Padding(
    padding: const EdgeInsets.all(16),
    child: InlineFilter(
      field: EntityField(
        reference: 'name',
        label: 'Cari Nama',
        type: 'string',
      ),
      initialValue: 'Metiska',
      config: const {
        'reference': 'name',
        'label': 'Cari Nama',
        'type': 'text',
        'clearable': true,
        'width': 240,
      },
      onChanged: (_) {},
    ),
  );
}
