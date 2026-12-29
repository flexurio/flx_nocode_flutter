import 'package:flutter/material.dart';
import 'package:flx_core_flutter/flx_core_flutter.dart' hide TColumn;
import 'package:flx_nocode_flutter/core/utils/js/string_js_interpolation.dart';
import 'package:flx_nocode_flutter/features/component/screen/widgets/component.dart';
import 'package:flx_nocode_flutter/features/entity/screen/widgets/action/action_widget_extension.dart';
import 'package:flx_nocode_flutter/flx_nocode_flutter.dart';
import 'package:flx_nocode_flutter/features/field/presentation/widgets/entity_field_tooltip.dart';
import 'package:get/get.dart';
import 'component_table_controller.dart';

extension ComponentTableWidgets on ComponentTable {
  Widget toWidget(JsonMap data) {
    return _ComponentTableWidget(
      key: ValueKey(id),
      component: this,
      data: data,
    );
  }

  Widget toMockWidget() {
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(8)),
              border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
            ),
            child: Row(
              children: [
                if (columns.isEmpty && actions.isEmpty)
                  const Text('No Columns',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w600))
                else ...[
                  ...columns.map((c) => Expanded(
                        flex: (c.width ?? 100).toInt(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            c.header,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      )),
                  if (actions.isNotEmpty)
                    Expanded(
                      flex: 150,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          actionsColumnTitle,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
          // Placeholder Rows
          for (var i = 0; i < 2; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: BoxDecoration(
                border: i == 0
                    ? Border(bottom: BorderSide(color: Colors.grey.shade100))
                    : null,
              ),
              child: Row(
                children: [
                  if (columns.isEmpty && actions.isEmpty)
                    const Text('-', style: TextStyle(fontSize: 12))
                  else ...[
                    ...columns.map((c) => Expanded(
                          flex: (c.width ?? 100).toInt(),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: c.component != null
                                ? c.component!.toMockWidget()
                                : Text(
                                    'Data ${i + 1}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                          ),
                        )),
                    if (actions.isNotEmpty)
                      const Expanded(
                        flex: 150,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Icon(
                              Icons.more_vert,
                              size: 16,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ComponentTableWidget extends StatefulWidget {
  const _ComponentTableWidget({
    super.key,
    required this.component,
    required this.data,
  });

  final ComponentTable component;
  final JsonMap data;

  @override
  State<_ComponentTableWidget> createState() => _ComponentTableWidgetState();
}

class _ComponentTableWidgetState extends State<_ComponentTableWidget> {
  late String tag;
  late ComponentTableController controller;

  @override
  void initState() {
    super.initState();
    tag = 'table_${widget.component.id}_${identityHashCode(this)}';
    controller = Get.put(
      ComponentTableController(
        component: widget.component,
        contextData: widget.data,
      ),
      tag: tag,
    );
  }

  @override
  void dispose() {
    Get.delete<ComponentTableController>(tag: tag);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _ComponentTableWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) {
      controller.updateContextData(widget.data);

      if (_shouldReload(oldWidget.data, widget.data)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            controller.loadData();
          }
        });
      }
    }
  }

  bool _shouldReload(JsonMap oldData, JsonMap newData) {
    // 1. Check if the resolved initial_value has changed
    if (widget.component.initial_value is String &&
        (widget.component.initial_value as String).contains('{{')) {
      final oldResolved = (widget.component.initial_value as String)
          .interpolateJavascript(oldData);
      final newResolved = (widget.component.initial_value as String)
          .interpolateJavascript(newData);

      if (oldResolved != newResolved) return true;
    }

    // 2. Check reference_id change
    if (widget.component.referenceId != null &&
        widget.component.referenceId!.isNotEmpty) {
      final oldValue = oldData[widget.component.referenceId];
      final newValue = newData[widget.component.referenceId];
      if (oldValue != newValue) return true;
    }

    // 3. Check explicit dependencies
    if (widget.component.dependsOn.isEmpty) return false;

    for (final depId in widget.component.dependsOn) {
      final oldValue = _getValue(oldData, depId);
      final newValue = _getValue(newData, depId);

      if (oldValue != newValue) return true;
    }

    return false;
  }

  dynamic _getValue(JsonMap data, String id) {
    final val = data[id];
    if (val is TextEditingController) return val.text;
    return val;
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      // Read the RxList inside Obx and pass an immutable snapshot downstream.
      // Passing the RxList itself defers its reads to YuhuTable's build, outside
      // this observer, so row updates can leave the table displaying stale data.
      final rows = controller.rows.toList(growable: false);

      // Optimize: prepare the current data once per build
      final currentData = widget.data.map((key, value) {
        if (value is TextEditingController) {
          return MapEntry(key, value.text);
        }
        return MapEntry(key, value);
      });

      var tableColumns = widget.component.columns.map((c) {
        return TableColumn<JsonMap>(
          title: c.header,
          width: c.width,
          builder: (row, index) {
            if (c.component != null) {
              return SizedBox(
                width: c.width,
                child: c.component!.toWidget(
                  isSmall: true,
                  data: {
                    ...widget.data,
                    ...row,
                    "current": row,
                    "row": row,
                    "data": row,
                    "tableId": widget.component.id,
                    "rowIndex": index,
                    "columnBody": c.body,
                    "entity": widget.data['entity'] ?? controller.tableEntity,
                    "tableEntity": controller.tableEntity,
                    "_on_success_callback": () {
                      controller.loadData();
                      final parentOnSuccess =
                          widget.data['_on_success_callback'];
                      if (parentOnSuccess is VoidCallback) {
                        parentOnSuccess();
                      }
                    },
                    "onRowChanged": (newData) =>
                        controller.onRowChanged(index, newData),
                  },
                ),
              );
            }

            final rawValue = controller.resolveValue(row, c.body);
            
            // If direct resolution fails and body contains interpolation, use body as template
            final text = (rawValue == null && c.body.contains('{{'))
                ? c.body
                : (rawValue?.toString() ?? "");

            final String interpolatedText = text.interpolateJavascript({
              ...currentData,
              ...row,
              "current": row,
              "row": row,
              "data": row,
              "columnBody": c.body,
            });

            return EntityFieldTooltip(
              message: interpolatedText,
              child: Text(interpolatedText),
            );
          },
        );
      }).toList();

      if (widget.component.actions.isNotEmpty) {
        final parentDataRaw = widget.data['parentData'];
        final List<Map<String, dynamic>> parentData = parentDataRaw is List
            ? parentDataRaw.cast<Map<String, dynamic>>()
            : [];

        tableColumns.add(
          TableColumn<JsonMap>(
            title: widget.component.actionsColumnTitle,
            width: 150,
            builder: (row, index) {
              return ActionsButton(
                children: widget.component.actions.buildButtonsSingleRow(
                  entity: controller.tableEntity,
                  context: context,
                  data: row,
                  parentData: parentData,
                  onSuccessCallback: () {
                    controller.loadData();
                    final parentOnSuccess =
                        widget.data['_on_success_callback'];
                    if (parentOnSuccess is VoidCallback) {
                      parentOnSuccess();
                    }
                  },
                ),
              );
            },
          ),
        );
      }

      if (tableColumns.isEmpty) {
        tableColumns = [
          TableColumn<JsonMap>(
            title: 'No Columns',
            width: 200,
            builder: (_, __) => const Text('-'),
          ),
        ];
      }

      final table = YuhuTable<JsonMap>(
        width: widget.component.width,
        data: rows,
        columns: tableColumns,
        freezeFirstColumn: widget.component.freezeFirstColumn,
        freezeLastColumn: widget.component.freezeLastColumn,
      );

      final double gapTop = widget.component.refreshGapTop ?? 12.0;
      final double gapBottom = widget.component.refreshGapBottom ?? 12.0;

      final Widget? refreshButton = widget.component.showRefresh
          ? Padding(
              padding: EdgeInsets.only(top: gapTop, bottom: gapBottom),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text(
                      'Refresh',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    onPressed: () => controller.loadData(isRefresh: true),
                  ),
                ],
              ),
            )
          : null;

      if (controller.error.value != null) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (refreshButton != null) refreshButton,
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Tooltip(
                message: 'Failed to load data: ${controller.error.value}',
                child: Row(
                  children: [
                    Icon(
                      Icons.error,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Failed to load data',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            table,
            const SizedBox(height: 16),
          ],
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (refreshButton != null) refreshButton,
          table,
          const SizedBox(height: 16),
        ],
      );
    });
  }
}
