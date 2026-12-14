import 'package:flx_core_flutter/flx_core_flutter.dart';
import 'package:flx_nocode_flutter/features/entity/models/action.dart';
import 'package:flx_nocode_flutter/features/entity/models/entity.dart';
import 'package:flx_nocode_flutter/features/entity/screen/widgets/action/action_widget_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ActionD detail placement & styling', () {
    test('parses placements, color, variant, order and falls back to icon_color', () {
      final action = ActionD.fromJson({
        'id': 'approve_doc',
        'name': 'Approve',
        'type': 'http',
        'placements': ['row', 'detail'],
        'order': 1,
        'icon': 'check_circle',
        'color': '#16A34A',
        'variant': 'filled',
        'permissions': ['approve_document'],
      });

      expect(action.placements, ['row', 'detail']);
      expect(action.isDetailPlacement, isTrue);
      expect(action.isRowPlacement, isTrue);
      expect(action.effectiveColor, '#16A34A');
      expect(action.variant, 'filled');
      expect(action.order, 1);

      final legacy = ActionD.fromJson({
        'id': 'legacy_action',
        'name': 'Legacy',
        'type': 'http',
        'icon_color': '#2563EB',
      });
      expect(legacy.placements, isEmpty);
      expect(legacy.isDetailPlacement, isFalse);
      expect(legacy.isRowPlacement, isTrue);
      expect(legacy.effectiveColor, '#2563EB');
    });

    test('detailActions filters, sorts by order, and singleRow excludes detail-only', () {
      final rowOnly = ActionD.fromJson({
        'id': 'row_only',
        'name': 'Row Only',
        'type': 'http',
      });
      final detailSecond = ActionD.fromJson({
        'id': 'detail_2',
        'name': 'Second',
        'type': 'http',
        'placements': ['detail'],
        'order': 2,
      });
      final detailFirst = ActionD.fromJson({
        'id': 'detail_1',
        'name': 'First',
        'type': 'http',
        'placements': ['row', 'detail'],
        'order': 1,
      });

      final all = [rowOnly, detailSecond, detailFirst];

      expect(
        all.detailActions().map((e) => e.id).toList(),
        ['detail_1', 'detail_2'],
      );
      expect(
        all.detailActions(inheritRowActions: true).map((e) => e.id).toList(),
        ['detail_1', 'detail_2', 'row_only'],
      );
      expect(
        all.singleRow.map((e) => e.id).toList(),
        ['row_only', 'detail_1'],
      );
    });
  });

  group('buildDetailActionItems', () {
    testWidgets('builds ActionButtonItem with color, icon, and evaluates rule', (tester) async {
      final entity = EntityCustom.fromJson({
        'id': 'documents',
        'label': 'Documents',
        'description': 'Documents',
        'fields': [],
        'backend': <String, dynamic>{},
        'actions': [
          {
            'id': 'approve_doc',
            'name': 'Approve',
            'type': 'http',
            'placements': ['detail'],
            'icon': 'check',
            'color': '#16A34A',
            'rule': {
              'all': [
                {
                  'field': 'status',
                  'op': '=',
                  'value': 'pending',
                },
              ],
            },
          },
        ],
      });

      late int pendingCount;
      late int approvedCount;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              pendingCount = entity.actions.detailActions().buildDetailActionItems(
                entity: entity,
                context: context,
                data: const {'id': 1, 'status': 'pending'},
                parentData: const [],
                bypassPermission: true,
              ).length;

              approvedCount = entity.actions.detailActions().buildDetailActionItems(
                entity: entity,
                context: context,
                data: const {'id': 1, 'status': 'approved'},
                parentData: const [],
                bypassPermission: true,
              ).length;

              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(pendingCount, 1);
      expect(approvedCount, 0);
    });
  });

  group('buildDetailModalButtons in CardForm', () {
    testWidgets('renders custom action buttons alongside Edit & Delete in CardForm',
        (tester) async {
      final entity = EntityCustom.fromJson({
        'id': 'invoice_tax',
        'label': 'Invoice Tax',
        'description': 'Invoice Tax',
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
            'id': 'edit_tax',
            'name': 'Edit',
            'type': 'open_page',
            'layout_form_id': 'edit_form',
            'placements': ['row', 'detail'],
            'order': 2,
            'color': '#F59E0B',
            'variant': 'filled',
          },
          {
            'id': 'delete_tax',
            'name': 'Delete',
            'type': 'http',
            'placements': ['row', 'detail'],
            'order': 3,
            'color': '#7F1D1D',
            'variant': 'filled',
          },
        ],
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              final buttons =
                  entity.actions.detailActions().buildDetailModalButtons(
                        entity: entity,
                        context: context,
                        data: const {'id': 2, 'status': 'active'},
                        parentData: const [],
                        bypassPermission: true,
                      );
              return Scaffold(
                body: CardForm(
                  popup: true,
                  title: 'View Invoice Tax',
                  icon: Icons.edit_note,
                  actions: [
                    Flexible(
                      child: Wrap(
                        spacing: 10,
                        children: buttons,
                      ),
                    ),
                  ],
                  child: const Text('ID: 2'),
                ),
              );
            },
          ),
        ),
      );

      expect(find.text('View Invoice Tax'), findsOneWidget);
      expect(find.text('Approve'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });
  });
}
