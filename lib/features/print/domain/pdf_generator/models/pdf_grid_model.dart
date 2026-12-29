import '../utils/pdf_unit_utils.dart';

/// Parsed configuration for the generic `type: "grid"` component.
class PdfGridModel {
  final List<dynamic> data;
  final int columns;
  final double rowGapPt;
  final double columnGapPt;
  final bool keepTogether;
  final String? emptyText;
  final Map<String, dynamic>? itemTemplate;
  final dynamic filter;
  final String? uniqueBy;
  final String? preferNonEmpty;
  final int? limit;
  final bool stretchIncompleteRow;

  const PdfGridModel({
    this.data = const [],
    this.columns = 3,
    this.rowGapPt = 4.0,
    this.columnGapPt = 4.0,
    this.keepTogether = false,
    this.emptyText,
    this.itemTemplate,
    this.filter,
    this.uniqueBy,
    this.preferNonEmpty,
    this.limit,
    this.stretchIncompleteRow = false,
  });

  factory PdfGridModel.fromJson(
    Map<String, dynamic> json,
    String defaultUnit,
  ) {
    final rawCols = json['columns'];
    int columns = 3;
    if (rawCols is int && rawCols > 0) {
      columns = rawCols;
    } else if (rawCols is num && rawCols > 0) {
      columns = rawCols.toInt();
    } else if (rawCols is String) {
      final parsed = int.tryParse(rawCols);
      if (parsed != null && parsed > 0) columns = parsed;
    }

    final baseGap = json['gap'] != null
        ? PdfUnitUtils.convertToPt(json['gap'], defaultUnit)
        : PdfUnitUtils.convertToPt(4, defaultUnit);
    final rowGapPt = json['row_gap'] != null
        ? PdfUnitUtils.convertToPt(json['row_gap'], defaultUnit)
        : baseGap;
    final columnGapPt = json['column_gap'] != null
        ? PdfUnitUtils.convertToPt(json['column_gap'], defaultUnit)
        : baseGap;

    final rawTemplate = json['item_template'];
    final itemTemplate =
        rawTemplate is Map ? Map<String, dynamic>.from(rawTemplate) : null;

    int? limit;
    final rawLimit = json['limit'];
    if (rawLimit is int && rawLimit > 0) {
      limit = rawLimit;
    } else if (rawLimit is num && rawLimit > 0) {
      limit = rawLimit.toInt();
    } else if (rawLimit is String) {
      final parsedLimit = int.tryParse(rawLimit);
      if (parsedLimit != null && parsedLimit > 0) limit = parsedLimit;
    }

    return PdfGridModel(
      data: json['data'] is List ? List<dynamic>.from(json['data'] as List) : const [],
      columns: columns,
      rowGapPt: rowGapPt,
      columnGapPt: columnGapPt,
      keepTogether: json['keep_together'] == true,
      emptyText: json['empty_text']?.toString(),
      itemTemplate: itemTemplate,
      filter: json['filter'],
      uniqueBy: json['unique_by']?.toString(),
      preferNonEmpty: json['prefer_non_empty']?.toString(),
      limit: limit,
      stretchIncompleteRow: json['stretch_incomplete_row'] == true,
    );
  }
}
