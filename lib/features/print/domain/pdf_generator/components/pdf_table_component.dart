import 'package:flx_nocode_flutter/features/print/domain/pdf_generator/components/pdf_grid_component.dart';
import 'package:flx_nocode_flutter/features/print/domain/pdf_generator/models/pdf_component_model.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/pdf_table_model.dart';
import '../utils/pdf_interpolation_utils.dart';
import '../utils/pdf_visibility_utils.dart';

class PdfTableComponent {
  static pw.Widget build(
    Map<String, dynamic> comp,
    String defaultUnit,
    Map<String, pw.ImageProvider> imageCache,
    Function(Map<String, dynamic>, String, Map<String, pw.ImageProvider>)
        buildRawChild, {
    PdfRawChildBuilder? buildRawChildWithContext,
    Map<String, dynamic> rootContext = const {},
  }) {
    final model = PdfTableModel.fromJson(comp, defaultUnit);

    // Derive column widths from any available configs
    final columnWidths = <int, pw.TableColumnWidth>{};
    List<PdfTableColumnModel>? refConfigs;

    if (model.header.isNotEmpty) {
      refConfigs = model.header.first is List
          ? model.header.first
          : model.header.cast<PdfTableColumnModel>();
    } else if (model.body.isNotEmpty) {
      final firstBody = model.body.first;
      if (firstBody is PdfTableStaticRowModel) {
        refConfigs = firstBody.cells;
      } else if (firstBody is List) {
        refConfigs = firstBody.cast<PdfTableColumnModel>();
      } else {
        refConfigs = model.body.cast<PdfTableColumnModel>();
      }
    }

    final hasExplicitWidth = model.widthPt != null && model.widthPt! > 0;
    if (refConfigs != null && refConfigs.isNotEmpty) {
      if (hasExplicitWidth) {
        double totalFlex = 0;
        for (final col in refConfigs) {
          totalFlex += (col.flex != null && col.flex! > 0) ? col.flex! : 1.0;
        }
        for (var i = 0; i < refConfigs.length; i++) {
          final f = (refConfigs[i].flex != null && refConfigs[i].flex! > 0)
              ? refConfigs[i].flex!
              : 1.0;
          columnWidths[i] =
              pw.FixedColumnWidth(model.widthPt! * (f / totalFlex));
        }
      } else {
        for (var i = 0; i < refConfigs.length; i++) {
          final flex = refConfigs[i].flex;
          if (flex != null) {
            columnWidths[i] = pw.FlexColumnWidth(flex);
          }
        }
      }
    }

    final tableRows = <pw.TableRow>[];
    final cellPadding = model.cellPadding ?? const pw.EdgeInsets.all(4);

    // Helper to render a single row of column models
    pw.TableRow buildRow(
      List<PdfTableColumnModel> configs, {
      PdfColor? bgColor,
      PdfColor? textColor,
      Map<String, dynamic>? rowContext,
      bool repeat = false,
    }) {
      final effectiveContext = rowContext ?? rootContext;
      return pw.TableRow(
        repeat: repeat,
        decoration: pw.BoxDecoration(color: bgColor),
        children: configs.map((config) {
          PdfComponentModel cellContent = config.content;

          // Interpolate if we have context (body rows)
          if (rowContext != null) {
            final interpolated = PdfInterpolationUtils.interpolate(
              cellContent.rawJson,
              rowContext,
            );
            cellContent = cellContent.copyWithInterpolatedJson(interpolated);

            if (config.templates != null || config.template != null) {
              PdfComponentModel? selectedTemplate;
              final index = rowContext['index'] as int;
              if (config.templates != null && config.templates!.isNotEmpty) {
                selectedTemplate =
                    config.templates![index % config.templates!.length];
              } else if (config.template != null) {
                selectedTemplate = config.template;
              }
              if (selectedTemplate != null) {
                final interpolatedTemplate = PdfInterpolationUtils.interpolate(
                  selectedTemplate.rawJson,
                  rowContext,
                );
                cellContent = selectedTemplate
                    .copyWithInterpolatedJson(interpolatedTemplate);
              }
            }
          }

          pw.Widget cellWidget;
          final json = cellContent.rawJson;
          if (json.containsKey('type')) {
            final childMap = Map<String, dynamic>.from(json);
            if (buildRawChildWithContext != null) {
              cellWidget = buildRawChildWithContext(
                childMap,
                defaultUnit,
                imageCache,
                contextData: effectiveContext,
              );
            } else {
              cellWidget = buildRawChild(childMap, defaultUnit, imageCache);
            }
          } else {
            cellWidget = pw.Text(
              json['value']?.toString() ?? '',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight:
                    bgColor != null ? pw.FontWeight.bold : pw.FontWeight.normal,
                color: textColor ?? PdfColors.black,
              ),
            );
          }

          return pw.Container(
            padding: cellPadding,
            alignment: _parseAlignment(config.align),
            child: cellWidget,
          );
        }).toList(),
      );
    }

    // Render Header
    if (model.header.isNotEmpty) {
      final textColor = model.headerTextColor ??
          (model.headerBgColor != null ? PdfColors.white : PdfColors.black);
      if (model.header.first is List) {
        for (final row in model.header) {
          tableRows.add(buildRow(
            row as List<PdfTableColumnModel>,
            bgColor: model.headerBgColor,
            textColor: textColor,
            repeat: true,
          ));
        }
      } else {
        tableRows.add(buildRow(
          model.header.cast<PdfTableColumnModel>(),
          bgColor: model.headerBgColor,
          textColor: textColor,
          repeat: true,
        ));
      }
    }

    // Render Body
    bool showEmptyBanner = false;
    if (model.body.isNotEmpty) {
      if (model.data.isNotEmpty) {
        // Dynamic data-driven rows
        final template = model.body.first is List
            ? model.body.first as List<PdfTableColumnModel>
            : (model.body.first is PdfTableStaticRowModel
                ? (model.body.first as PdfTableStaticRowModel).cells
                : model.body.cast<PdfTableColumnModel>());

        final filteredRows = <Map<dynamic, dynamic>>[];
        for (var i = 0; i < model.data.length; i++) {
          final rawRow = model.data[i];
          if (rawRow is! Map) continue;
          if (model.filter != null) {
            final checkCtx = _buildRowContext(rootContext, rawRow, i);
            if (!PdfVisibilityUtils.isVisible(model.filter, checkCtx)) {
              continue;
            }
          }
          filteredRows.add(rawRow);
        }

        final finalRows = PdfGridComponent.applyUniqueBy(
          filteredRows,
          uniqueBy: model.uniqueBy,
          preferNonEmpty: model.preferNonEmpty,
        );

        int rowIndex = 0;
        for (final rawRow in finalRows) {
          if (rawRow is! Map) continue;
          final context = _buildRowContext(rootContext, rawRow, rowIndex);
          tableRows.add(buildRow(template, rowContext: context));
          rowIndex++;
        }
      } else if (model.emptyText != null &&
          model.emptyText!.trim().isNotEmpty) {
        showEmptyBanner = true;
      } else if (model.hasDataBinding && _bodyContainsPlaceholders(model.body)) {
        // Dynamic table bound to an empty list without empty_text: do not leak
        // raw `{{item.*}}` / `{{data.*}}` placeholders into the PDF.
      } else {
        // Static rows
        if (model.body.first is PdfTableStaticRowModel) {
          for (final row in model.body.whereType<PdfTableStaticRowModel>()) {
            if (!PdfVisibilityUtils.isVisible(row.visibleIf, rootContext)) {
              continue;
            }
            tableRows.add(buildRow(row.cells));
          }
        } else if (model.body.first is List) {
          for (final row in model.body) {
            tableRows.add(buildRow(row as List<PdfTableColumnModel>));
          }
        } else {
          tableRows.add(buildRow(model.body.cast<PdfTableColumnModel>()));
        }
      }
    }

    // Render Footer
    if (model.footer.isNotEmpty) {
      if (model.footer.first is List) {
        for (final row in model.footer) {
          tableRows.add(buildRow(row as List<PdfTableColumnModel>));
        }
      } else {
        tableRows.add(buildRow(model.footer.cast<PdfTableColumnModel>()));
      }
    }

    final tableWidget = pw.Table(
      tableWidth: hasExplicitWidth ? pw.TableWidth.min : pw.TableWidth.max,
      columnWidths: columnWidths,
      border: pw.TableBorder.all(color: PdfColors.grey, width: 0.5),
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.full,
      children: tableRows,
    );

    if (showEmptyBanner) {
      return pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          if (tableRows.isNotEmpty) tableWidget,
          pw.Container(
            width: hasExplicitWidth ? model.widthPt : null,
            padding: cellPadding,
            decoration: pw.BoxDecoration(
              border: pw.Border(
                left: const pw.BorderSide(color: PdfColors.grey, width: 0.5),
                right: const pw.BorderSide(color: PdfColors.grey, width: 0.5),
                bottom: const pw.BorderSide(color: PdfColors.grey, width: 0.5),
                top: tableRows.isEmpty
                    ? const pw.BorderSide(color: PdfColors.grey, width: 0.5)
                    : pw.BorderSide.none,
              ),
            ),
            alignment: pw.Alignment.center,
            child: pw.Text(
              model.emptyText!,
              style: pw.TextStyle(
                fontSize: 9,
                fontStyle: pw.FontStyle.italic,
                color: PdfColors.grey700,
              ),
            ),
          ),
        ],
      );
    }

    return tableWidget;
  }

  static Map<String, dynamic> _buildRowContext(
    Map<String, dynamic> rootContext,
    Map<dynamic, dynamic> rawRow,
    int rowIndex,
  ) {
    final context = <String, dynamic>{
      ...rootContext,
      'item': rawRow,
      'data': rawRow,
      'index': rowIndex,
      'no': rowIndex + 1,
    };
    for (final entry in rawRow.entries) {
      final k = entry.key.toString();
      if (k != 'data' && k != 'sources' && k != 'item') {
        context.putIfAbsent(k, () => entry.value);
      }
    }
    return context;
  }

  static pw.Alignment _parseAlignment(String? align) {
    final value = align?.toLowerCase() ?? '';

    double x = -1.0; // Default: Left
    double y = 0.0; // Default: Middle

    if (value.contains('center')) {
      x = 0.0;
    } else if (value.contains('right') || value.contains('end')) {
      x = 1.0;
    }

    if (value.contains('top')) {
      y = -1.0;
    } else if (value.contains('bottom')) {
      y = 1.0;
    } else if (value.contains('middle')) {
      y = 0.0;
    }

    // Special case for 'center' only - assume both horizontal and vertical center
    if (value == 'center') {
      x = 0.0;
      y = 0.0;
    }

    return pw.Alignment(x, y);
  }

  static bool _bodyContainsPlaceholders(List<dynamic> body) {
    bool containsInJson(dynamic node) {
      if (node is String) return node.contains('{{') && node.contains('}}');
      if (node is Map) return node.values.any(containsInJson);
      if (node is List) return node.any(containsInJson);
      return false;
    }

    for (final item in body) {
      if (item is PdfTableStaticRowModel) {
        if (_bodyContainsPlaceholders(item.cells)) return true;
      } else if (item is List) {
        if (_bodyContainsPlaceholders(item)) return true;
      } else if (item is PdfTableColumnModel) {
        if (containsInJson(item.content.rawJson)) return true;
      }
    }
    return false;
  }
}
