import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../utils/pdf_unit_utils.dart';
import 'pdf_component_model.dart';

class PdfTableColumnModel {
  final PdfComponentModel content;
  final double? flex;
  final String? align;
  final List<PdfComponentModel>? templates;
  final PdfComponentModel? template;

  PdfTableColumnModel({
    required this.content,
    this.flex,
    this.align,
    this.templates,
    this.template,
  });

  factory PdfTableColumnModel.fromJson(Map<String, dynamic> json) {
    final contentJson = json['content'] ?? json['value'];

    final templatesList = json['templates'] as List<dynamic>?;
    final templateMap = json['template'];

    return PdfTableColumnModel(
      content: PdfComponentModel.fromJson(contentJson),
      flex: json['flex'] is num
          ? (json['flex'] as num).toDouble()
          : (json['flex'] is String ? double.tryParse(json['flex']) : null),
      align: json['align']?.toString(),
      templates:
          templatesList?.map((t) => PdfComponentModel.fromJson(t)).toList(),
      template:
          templateMap != null ? PdfComponentModel.fromJson(templateMap) : null,
    );
  }
}

class PdfTableStaticRowModel {
  final List<PdfTableColumnModel> cells;
  final dynamic visibleIf;

  const PdfTableStaticRowModel({
    required this.cells,
    this.visibleIf,
  });
}

class PdfTableModel {
  final List<dynamic> header;
  final List<dynamic> body;
  final List<dynamic> footer;
  final List<dynamic> data;
  final bool hasDataBinding;
  final String? emptyText;
  final pw.EdgeInsetsGeometry? cellPadding;
  final PdfColor? headerBgColor;
  final PdfColor? headerTextColor;
  final double? widthPt;
  final dynamic filter;
  final String? uniqueBy;
  final String? preferNonEmpty;

  PdfTableModel({
    this.header = const [],
    this.body = const [],
    this.footer = const [],
    this.data = const [],
    this.hasDataBinding = false,
    this.emptyText,
    this.cellPadding,
    this.headerBgColor,
    this.headerTextColor,
    this.widthPt,
    this.filter,
    this.uniqueBy,
    this.preferNonEmpty,
  });

  factory PdfTableModel.fromJson(
    Map<String, dynamic> json,
    String defaultUnit,
  ) {
    dynamic parseSection(dynamic section) {
      if (section is! List || section.isEmpty) return [];

      // List of conditional row maps: [{"visible_if": ..., "cells": [...]}, ...]
      if (section.first is Map &&
          (section.first as Map).containsKey('cells') &&
          (section.first as Map)['cells'] is List) {
        return section.map((row) {
          if (row is! Map) {
            return const PdfTableStaticRowModel(cells: []);
          }
          final rawCells = row['cells'] as List? ?? const [];
          return PdfTableStaticRowModel(
            visibleIf: row['visible_if'],
            cells: rawCells
                .whereType<Map>()
                .map((item) => PdfTableColumnModel.fromJson(
                    Map<String, dynamic>.from(item)))
                .toList(),
          );
        }).toList();
      }

      // Check if it's a list of rows (List<List>)
      if (section.first is List) {
        return section.map((row) {
          if (row is! List) return <PdfTableColumnModel>[];
          return row
              .map((item) =>
                  PdfTableColumnModel.fromJson(Map<String, dynamic>.from(item)))
              .toList();
        }).toList();
      }

      // It's a single row/template
      return section
          .map((item) =>
              PdfTableColumnModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }

    final hasDataBinding = json.containsKey('data') && json['data'] != null;

    return PdfTableModel(
      header: parseSection(json['header']),
      body: parseSection(json['body']),
      footer: parseSection(json['footer']),
      data: json['data'] is List ? json['data'] as List : [],
      hasDataBinding: hasDataBinding,
      emptyText: json['empty_text']?.toString(),
      cellPadding:
          PdfUnitUtils.parseEdgeInsets(json['cell_padding'], defaultUnit),
      headerBgColor: json['header_background_color'] != null
          ? PdfColor.fromHex(json['header_background_color'].toString())
          : null,
      headerTextColor: json['header_text_color'] != null
          ? PdfColor.fromHex(json['header_text_color'].toString())
          : null,
      widthPt: json['width'] != null
          ? PdfUnitUtils.convertToPt(json['width'], defaultUnit)
          : null,
      filter: json['filter'],
      uniqueBy: json['unique_by']?.toString(),
      preferNonEmpty: json['prefer_non_empty']?.toString(),
    );
  }
}
