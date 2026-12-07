import 'package:flutter/material.dart';
import 'package:flx_core_flutter/flx_core_flutter.dart';
import 'package:flx_nocode_flutter/flx_nocode_flutter.dart';
import 'package:flx_nocode_flutter/src/app/view/widget/error.dart';

extension DViewWidget on DView {
  Widget buttonLarge(
    BuildContext context,
    Map<String, dynamic> data,
    List<Map<String, dynamic>> parentData,
    bool bypassPermission, {
    bool expanded = false,
    VoidCallback? onRefresh,
    EntityCustom? entityOverride,
    bool forceLoading = false,
    Map<String, dynamic>? filters,
  }) {
    if (forceLoading) {
      return _buildLoading(context, expanded);
    }

    if (entityOverride != null) {
      return _buildButton(
        context,
        entityOverride,
        data,
        parentData,
        bypassPermission,
        expanded,
        onRefresh,
        filters: filters,
      );
    }

    // Builder memakai `ctx`, bukan `context`: tombol ini dirender di dalam popup ActionsButton
    // yang ditutup pada onPointerUp, sehingga context builder sudah nonaktif saat onPressed
    // jalan dan Navigator.push gagal diam-diam ("View <label>" tidak membuka apa-apa).
    // Navigasi memakai `context` pemanggil (tabel), yang tetap hidup.
    return FutureBuilder<EntityCustom?>(
      future: EntityCustom.getEntity(entity),
      builder: (ctx, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoading(ctx, expanded);
        }

        final e = snapshot.data;

        if (e == null) {
          return NoCodeError('Entity not found! Id: $entity');
        }

        return _buildButton(
          context,
          e,
          data,
          parentData,
          bypassPermission,
          expanded,
          onRefresh,
          filters: filters,
        );
      },
    );
  }

  Widget _buildButton(
    BuildContext context,
    EntityCustom e,
    Map<String, dynamic> data,
    List<Map<String, dynamic>> parentData,
    bool bypassPermission,
    bool expanded,
    VoidCallback? onRefresh, {
    Map<String, dynamic>? filters,
  }) {
    return LightButton(
      action: DataAction.view,
      title: label,
      permission: null,
      onPressed: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MenuCustom.fromId(
              parentData: List.from(parentData)..add(data),
              breadcrumbList: [e.label],
              entityId: entity,
              initialFilters: this.filters(e, data, parentData, filters),
              bypassPermission: bypassPermission,
            ),
          ),
        );
        onRefresh?.call();
      },
      expanded: expanded,
    );
  }

  Widget _buildLoading(BuildContext context, bool expanded) {
    return LightButton(
      permission: null,
      action: DataAction.view,
      title: label,
      isInProgress: true,
      expanded: expanded,
      onPressed: () {},
    );
  }
}

extension ListDViewWidget on List<DView> {
  List<Widget> buildButtons(BuildContext context, Map<String, dynamic> data,
      List<Map<String, dynamic>> parentData, bool bypassPermission,
      {bool expanded = false,
      VoidCallback? onRefresh,
      Map<String, dynamic>? filters}) {
    final filtered = this.where((e) {
      if (e.rule == null) {
        return true;
      }

      final result = e.rule!.evaluate(data);

      return result;
    }).toList();

    return filtered
        .map(
          (e) => e.buttonLarge(
            context,
            data,
            parentData,
            bypassPermission,
            expanded: expanded,
            onRefresh: onRefresh,
            filters: filters,
          ),
        )
        .toList();
  }
}
