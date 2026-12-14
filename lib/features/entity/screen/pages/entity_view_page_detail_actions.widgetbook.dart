import 'package:flx_nocode_flutter/features/entity/models/entity.dart';
import 'package:flx_nocode_flutter/features/entity/screen/pages/enitity_view_page.dart';
import 'package:flutter/material.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

@widgetbook.UseCase(
  name: 'With Custom Detail Actions',
  type: EntityViewPage,
  path: '[Data & Fields]/Pages',
)
Widget entityViewPageWithCustomDetailActions(BuildContext context) {
  final entity = EntityCustom.fromJson({
    'id': 'documents',
    'label': 'Dokumen Approval',
    'description': 'Dokumen Approval',
    'bypass_all_permissions': true,
    'fields': [
      {'label': 'ID', 'reference': 'id', 'type': 'number'},
      {'label': 'Status', 'reference': 'status', 'type': 'text'},
    ],
    'layout_form': [
      {
        'label': 'view',
        'groups': [
          {
            'title': 'DETAIL DOKUMEN',
            'rows': [
              {
                'columns': 2,
                'fields': ['id', 'status'],
              },
            ],
          },
        ],
      },
    ],
    'backend': <String, dynamic>{},
    'actions': [
      {
        'id': 'approve_doc',
        'name': 'Approve',
        'type': 'http',
        'placements': ['row', 'detail'],
        'order': 1,
        'icon': 'check_circle',
        'color': '#16A34A',
        'variant': 'filled',
      },
      {
        'id': 'print_doc',
        'name': 'Cetak PDF',
        'type': 'print',
        'placements': ['detail'],
        'order': 2,
        'icon': 'print',
        'color': '#2563EB',
        'variant': 'outlined',
      },
    ],
  });

  return EntityViewPage.prepare(
    entity: entity,
    data: const {'id': 101, 'status': 'pending'},
    embedded: true,
    dummy: true,
    parentData: const [],
  );
}
