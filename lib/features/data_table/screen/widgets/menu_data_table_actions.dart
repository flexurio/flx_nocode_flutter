import 'package:flx_core_flutter/flx_core_flutter.dart';
import 'package:flx_nocode_flutter/features/entity/screen/widgets/action/action_widget_extension.dart';
import 'package:flx_nocode_flutter/flx_nocode_flutter.dart';
import 'package:flx_nocode_flutter/src/app/model/filter.dart';
import 'package:flx_nocode_flutter/src/app/view/widget/filter.dart';
import 'package:flutter/material.dart';

class MenuDataTableActions extends StatelessWidget {
  const MenuDataTableActions({
    super.key,
    required this.entity,
    required this.parentData,
    required this.embedded,
    required this.bypassPermission,
    required this.filters,
    required this.refreshButton,
    required this.onFilterChanged,
    required this.onRefresh,
    this.pageOptions,
    this.status,
  });

  final EntityCustom entity;
  final List<Map<String, dynamic>> parentData;
  final bool embedded;
  final bool bypassPermission;
  final List<Filter> filters;
  final Widget refreshButton;
  final ValueChanged<List<Filter>> onFilterChanged;
  final VoidCallback onRefresh;
  final PageOptions<Map<String, dynamic>>? pageOptions;
  final Status? status;

  List<EntityField> _resolveFilterDialogFields() {
    if (entity.filters.isNotEmpty) {
      final paramFilterFields = entity.filters
          .where((e) => e.sendAsParam)
          .map((e) => entity.getField(e.reference))
          .whereType<EntityField>()
          .toList();
      if (paramFilterFields.isNotEmpty) {
        return paramFilterFields;
      }
      final routingRefs = entity.filters
          .where((e) => !e.sendAsParam)
          .map((e) => e.reference)
          .toSet();
      return entity.fields
          .where((f) => !routingRefs.contains(f.reference))
          .toList();
    }
    return entity.fields;
  }

  Map<String, dynamic> _buildEvalData() {
    return <String, dynamic>{
      ...filters.toMap(),
      if (pageOptions != null) ...{
        'table_total_rows': status == Status.loaded ? pageOptions!.totalRows : -1,
        'table_data_length': status == Status.loaded ? pageOptions!.data.length : -1,
        'table_data': pageOptions!.data,
        'total_rows': status == Status.loaded ? pageOptions!.totalRows : -1,
        'data_length': status == Status.loaded ? pageOptions!.data.length : -1,
        'is_table_loaded': status == Status.loaded,
        'is_table_empty': status == Status.loaded && pageOptions!.data.isEmpty,
      },
      if (parentData.isNotEmpty) ...parentData.first,
    };
  }

  @override
  Widget build(BuildContext context) {
    final evalData = _buildEvalData();

    return Wrap(
      spacing: 12,
      crossAxisAlignment: WrapCrossAlignment.end,
      runAlignment: WrapAlignment.end,
      alignment: WrapAlignment.end,
      children: [
        _buildButtonExports(context, evalData),
        if (entity.hideFilters != true)
          FilterButton(
            fields: _resolveFilterDialogFields(),
            currentFilters: filters.where((f) => f.sendAsParam).toList(),
            onFilterChanged: onFilterChanged,
          ),
        ..._buildHomeActions(context, evalData),
        refreshButton,
        ...entity.actionsHome
            .where((action) => action.type != ActionType.export)
            .where((action) => action.isVisibleFor(
                  evalData,
                  parentData: parentData,
                  entity: entity,
                  bypassPermission: bypassPermission,
                ))
            .map((e) => e.buildButtonRegular(
                  context: context,
                  entity: entity,
                  parentData: parentData,
                  filters: filters.toMap(),
                  evalData: evalData,
                  bypassPermission: bypassPermission,
                  onSuccess: onRefresh,
                )),
      ],
    );
  }

  Widget _buildButtonExports(BuildContext context, Map<String, dynamic> evalData) {
    final exportButtons = <Widget>[];

    exportButtons.addAll(entity.exports
        .where((e) => e.visibility)
        .map((e) => e.buildButton(filters: filters, entityFields: entity.fields)));

    exportButtons.addAll(entity.actionsHome
        .where((e) => e.type == ActionType.export)
        .where((action) => action.isVisibleFor(
              evalData,
              parentData: parentData,
              entity: entity,
              bypassPermission: bypassPermission,
            ))
        .map((e) => e.buildButtonRegular(
              context: context,
              entity: entity,
              parentData: parentData,
              filters: filters.toMap(),
              evalData: evalData,
              bypassPermission: bypassPermission,
              onSuccess: onRefresh,
            )));

    if (exportButtons.isEmpty) return const SizedBox.shrink();

    return LightButtonSmallGroup(
      action: DataAction.export,
      childrenList: exportButtons,
    );
  }

  List<Widget> _buildHomeActions(
    BuildContext context,
    Map<String, dynamic> evalData,
  ) {
    final actions = entity.layoutForm.homeActionForms.where(
      (action) => AccessPolicyEvaluator.instance.canAccessLayoutForm(
        action,
        data: evalData,
        parentData: parentData,
      ),
    );
    return actions.map((action) {
      return LightButtonSmall(
        title: action.label,
        action: DataAction.reprocess,
        permissions: null,
        onPressed: () async {
          await Navigator.push(
            context,
            EntityCreatePageOld.route(
              layoutForm: action,
              entity: entity,
              onSuccess: (_) => onRefresh(),
              embedded: false,
              parentData: parentData,
              filters: filters.toMap(),
            ),
          );
        },
      );
    }).toList();
  }
}
