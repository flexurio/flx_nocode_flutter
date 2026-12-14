import 'package:flx_core_flutter/flx_core_flutter.dart';
import 'package:flx_nocode_flutter/features/entity/models/action.dart';
import 'package:flx_nocode_flutter/features/entity/models/entity.dart';
import 'package:flx_nocode_flutter/features/entity/screen/pages/enitity_view_page.dart';
import 'package:flx_nocode_flutter/features/entity/screen/widgets/action/action_widget_extension.dart';
import 'package:flutter/material.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

@widgetbook.UseCase(
  name: 'View Detail Modal (CardForm Custom Actions)',
  type: CardForm,
  path: '[Popups]/Forms',
)
Widget cardFormViewDetailCustomActions(BuildContext context) {
  final entity = EntityCustom.fromJson({
    'id': 'invoice_tax',
    'label': 'Invoice Tax',
    'description': 'Invoice Tax',
    'bypass_all_permissions': true,
    'fields': [],
    'backend': <String, dynamic>{},
    'actions': [
      {
        'id': 'approve_tax',
        'name': 'Approve',
        'type': 'http',
        'placements': ['row', 'detail'],
        'order': 1,
        'icon': 'check',
        'color': '#16A34A',
        'variant': 'filled',
      },
      {
        'id': 'print_tax',
        'name': 'Print',
        'type': 'print',
        'placements': ['detail'],
        'order': 2,
        'icon': 'print',
        'color': '#2563EB',
        'variant': 'outlined',
      },
      {
        'id': 'edit_tax',
        'name': 'Edit',
        'type': 'http',
        'placements': ['row', 'detail'],
        'order': 3,
        'color': '#FBBF24',
        'variant': 'filled',
      },
      {
        'id': 'delete_tax',
        'name': 'Delete',
        'type': 'http',
        'placements': ['row', 'detail'],
        'order': 4,
        'color': '#701A43',
        'variant': 'filled',
      },
    ],
  });

  final buttons = entity.actions.detailActions().buildDetailModalButtons(
        entity: entity,
        context: context,
        data: const {'id': 2, 'tax_invoice_number': '101010101', 'status': 'active'},
        parentData: const [],
        bypassPermission: true,
      );

  return Center(
    child: CardForm(
      popup: true,
      title: 'View Invoice Tax',
      icon: Icons.edit_note,
      actions: [
        Flexible(
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            runSpacing: 8,
            children: buttons,
          ),
        ),
      ],
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ID: 2'),
          SizedBox(height: 8),
          Text('Tax Invoice Number: 101010101'),
          SizedBox(height: 8),
          Text('Status: active'),
        ],
      ),
    ),
  );
}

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
