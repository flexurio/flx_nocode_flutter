import 'package:flutter_test/flutter_test.dart';
import 'package:flx_nocode_flutter/features/print/domain/json_pdf_generator.dart';
import 'package:flx_nocode_flutter/features/print/domain/pdf_generator/components/pdf_grid_component.dart';
import 'package:flx_nocode_flutter/features/print/domain/pdf_generator/pdf_component_factory.dart';
import 'package:flx_nocode_flutter/features/print/domain/pdf_generator/utils/pdf_data_utils.dart';
import 'package:flx_nocode_flutter/shared/services/http_request_executor.dart';
import 'package:flx_nocode_flutter/src/app/model/configuration.dart';
import 'package:flx_nocode_flutter/src/app/model/user.dart';
import 'package:flx_nocode_flutter/src/app/resource/user_repository.dart';
import 'package:pdf/widgets.dart' as pw;

class _FakeExecutor implements HttpRequestExecutor {
  final Map<String, HttpRequestResult> responses;

  _FakeExecutor(this.responses);

  @override
  Future<HttpRequestResult> execute(HttpRequestConfig config) async {
    for (final entry in responses.entries) {
      if (config.url.contains(entry.key)) {
        return entry.value;
      }
    }
    return HttpRequestResult.success(statusCode: 200, data: {'data': []});
  }
}

void main() {
  setUpAll(() {
    Configuration.instance = Configuration.empty().copyWith(
      backendHost: 'http://localhost:8080',
    );
    UserRepositoryAppNocode.instance = UserRepositoryAppNocode();
    UserRepositoryAppNocode.instance.userApp = UserAppNocode(
      id: 1,
      name: 'Test',
      role: 'admin',
    );
    UserRepositoryAppNocode.instance.token = 'test_token';
  });

  group('layout_print opt-in enhancements & isolation', () {
    test(
      'formats wall-clock ISO dates without midnight timezone shift and resolves lookup with fallback',
      () {
        final eveningDateText = PdfComponentFactory.buildRawComponent(
          {
            'type': 'text',
            'value': '2026-12-28T19:45:00Z',
            'date_format': 'dd/MM/yyyy',
            'font_size': 8,
          },
          'mm',
          const {},
        );
        expect(eveningDateText, isA<pw.Text>());
        expect((eveningDateText as pw.Text).text.toPlainText(), '28/12/2026');

        final lookupMatched = PdfComponentFactory.buildRawComponent(
          {
            'type': 'text',
            'value': '2201001',
            'lookup': {
              'source': 'users',
              'match_field': 'nip',
              'display_field': 'initial',
              'prefix': 'OK by ',
            },
            'font_size': 8,
          },
          'mm',
          const {},
          contextData: {
            'sources': {
              'users': [
                {'nip': '2201001', 'initial': 'ABN'},
              ],
            },
          },
        );
        expect((lookupMatched as pw.Text).text.toPlainText(), 'OK by ABN');

        // Unmatched initial remains untouched (fallback)
        final lookupFallback = PdfComponentFactory.buildRawComponent(
          {
            'type': 'text',
            'value': 'BFW',
            'lookup': {
              'source': 'users',
              'match_field': 'nip',
              'display_field': 'initial',
            },
            'font_size': 8,
          },
          'mm',
          const {},
          contextData: {
            'sources': {
              'users': [
                {'nip': '2201001', 'initial': 'ABN'},
              ],
            },
          },
        );
        expect((lookupFallback as pw.Text).text.toPlainText(), 'BFW');

        // Plain text without date_format or lookup behaves identically to legacy
        final legacyText = PdfComponentFactory.buildRawComponent(
          {
            'type': 'text',
            'value': '2026-12-28T19:45:00Z',
            'font_size': 8,
          },
          'mm',
          const {},
        );
        expect(
          (legacyText as pw.Text).text.toPlainText(),
          '2026-12-28T19:45:00Z',
        );

        // Shared helpers in PdfDataUtils work independently of grid/table
        final rowCtx = PdfDataUtils.buildItemContext(
          {'header_key': 'H1', 'data': 'root_data'},
          {'dic': 'QA'},
          0,
          includeDataAlias: true,
        );
        expect(rowCtx['header_key'], 'H1');
        expect(rowCtx['item'], {'dic': 'QA'});
        expect(rowCtx['data'], {'dic': 'QA'});
        expect(rowCtx['dic'], 'QA');
        expect(rowCtx['no'], 1);
      },
    );

    test(
      'grid filter, multi-field prefer_non_empty unique_by, limit, and stretch_incomplete_row work without affecting default grid',
      () {
        final details = [
          {
            'document_reviewed_name': 'Mengetahui',
            'dic': 'AC',
            'is_document_review_response': null,
            'document_review_response_description': '',
            'document_review_response_by': null,
          },
          {
            'document_reviewed_name': 'URS',
            'dic': 'QA',
            'is_document_review_response': 1,
            'document_review_response_description': '',
            'document_review_response_by': '3110463',
          },
          {
            'document_reviewed_name': 'SOP',
            'dic': 'QA',
            'is_document_review_response': 1,
            'document_review_response_description': 'Lengkap dan sesuai',
            'document_review_response_by': '3110463',
          },
          {
            'document_reviewed_name': 'Software',
            'dic': 'VN',
            'is_document_review_response': null,
            'document_review_response_description': '',
            'document_review_response_by': null,
          },
        ];

        final capturedTexts = <String>[];
        final widgets = PdfGridComponent.buildWidgets(
          {
            'type': 'grid',
            'columns': 1,
            'row_gap': 0,
            'column_gap': 0,
            'data': details,
            'filter': {
              'all': [
                {
                  'field': 'item.document_reviewed_name',
                  'op': '!=',
                  'value': 'Mengetahui',
                },
              ],
            },
            'unique_by': 'dic',
            'prefer_non_empty':
                'document_review_response_description,document_review_response_by,is_document_review_response',
            'item_template': {
              'type': 'text',
              'value':
                  '{{item.dic}}:{{item.document_review_response_description}}',
            },
          },
          'mm',
          const {},
          (c, u, cache, {contextData}) {
            capturedTexts.add(c['value']?.toString() ?? '');
            return PdfComponentFactory.buildRawComponent(
              c,
              u,
              cache,
              contextData: contextData ?? const {},
            );
          },
        );

        expect(widgets.length, 2);
        expect(capturedTexts, ['QA:Lengkap dan sesuai', 'VN:']);

        // Limit = 1 picks only the first matching item
        final limitedTexts = <String>[];
        PdfGridComponent.buildWidgets(
          {
            'type': 'grid',
            'columns': 1,
            'limit': 1,
            'data': details,
            'filter': {
              'all': [
                {'field': 'item.dic', 'op': '=', 'value': 'QA'},
              ],
            },
            'item_template': {
              'type': 'text',
              'value': '{{item.document_reviewed_name}}',
            },
          },
          'mm',
          const {},
          (c, u, cache, {contextData}) {
            limitedTexts.add(c['value']?.toString() ?? '');
            return pw.Text(c['value']?.toString() ?? '');
          },
        );
        expect(limitedTexts, ['URS']);

        // Default layoutCardRows preserves 4 column widths even for 3 cards
        final defaultRows = PdfGridComponent.layoutCardRows(
          [pw.Text('A'), pw.Text('B'), pw.Text('C')],
          columns: 4,
          rowGapPt: 0,
          columnGapPt: 0,
          keepTogether: false,
        );
        final defaultTable =
            (defaultRows.single as pw.Padding).child as pw.Table;
        expect(defaultTable.children.single.children.length, 4);

        // stretchIncompleteRow: true stretches 3 cards across 3 equal columns
        final stretchedRows = PdfGridComponent.layoutCardRows(
          [pw.Text('A'), pw.Text('B'), pw.Text('C')],
          columns: 4,
          rowGapPt: 0,
          columnGapPt: 0,
          keepTogether: false,
          stretchIncompleteRow: true,
        );
        final stretchedTable =
            (stretchedRows.single as pw.Padding).child as pw.Table;
        expect(stretchedTable.children.single.children.length, 3);
      },
    );

    test(
      'PdfDataUtils.fetchAllHttpData non-destructively backfills single-row header fields while keeping existing context values',
      () async {
        final contextData = <String, dynamic>{
          'id': 'PCC/01/2612/025',
          'spv_qa_completion_change_control_notes': 'note from header',
          'title_qrm': null,
        };
        final jsonWithOptIn = <String, dynamic>{
          'type': 'table',
          'backfill_single_row': true,
          'http_data': {
            'method': 'GET',
            'url': 'https://example.com/vw_print_change_controls?limit=1',
          },
        };

        await PdfDataUtils.fetchAllHttpData(
          jsonWithOptIn,
          contextData,
          executor: _FakeExecutor({
            'vw_print_change_controls': HttpRequestResult.success(
              statusCode: 200,
              data: {
                'data': [
                  {
                    'header_id': 'PCC/01/2612/025',
                    'title_qrm': 'QRM-001',
                    'type_name': 'Sistem Manajemen Mutu',
                    'spv_qa_completion_change_control_notes':
                        'should not clobber',
                  },
                ],
              },
            ),
          }),
        );

        expect(contextData['id'], 'PCC/01/2612/025');
        expect(contextData['title_qrm'], 'QRM-001');
        expect(contextData['type_name'], 'Sistem Manajemen Mutu');
        expect(
          contextData['spv_qa_completion_change_control_notes'],
          'note from header',
        );
        expect(contextData['data'], isA<List>());
        expect((contextData['data'] as List).length, 1);

        // Without `backfill_single_row: true`, single-row detail queries do NOT leak fields to top-level contextData
        final isolatedContext = <String, dynamic>{'id': 'PCC/01/2612/025'};
        final jsonDefault = <String, dynamic>{
          'type': 'table',
          'http_data': {
            'method': 'GET',
            'url': 'https://example.com/details?limit=1',
          },
        };
        await PdfDataUtils.fetchAllHttpData(
          jsonDefault,
          isolatedContext,
          executor: _FakeExecutor({
            'details': HttpRequestResult.success(
              statusCode: 200,
              data: {
                'data': [
                  {'leaked_field': 'should_not_leak'},
                ],
              },
            ),
          }),
        );
        expect(isolatedContext.containsKey('leaked_field'), isFalse);
      },
    );

    test('end-to-end JsonPdfGenerator generates valid PDF bytes', () async {
      final config = <String, dynamic>{
        'id': 'test_print',
        'name': 'Test Print',
        'layout_type': 'document',
        'unit': 'mm',
        'page_size': 'A4',
        'content': [
          {
            'type': 'text',
            'value': '{{due_date}}',
            'date_format': 'dd/MM/yyyy',
            'font_size': 8,
          },
          {
            'type': 'grid',
            'columns': 4,
            'stretch_incomplete_row': true,
            'data': '{{sources.details}}',
            'filter': {
              'all': [
                {
                  'field': 'item.document_reviewed_name',
                  'op': '!=',
                  'value': 'Mengetahui',
                },
              ],
            },
            'item_template': {
              'type': 'text',
              'value': '{{item.document_reviewed_name}}',
              'font_size': 8,
            },
          },
        ],
      };

      final bytes = await JsonPdfGenerator.generate(
        config,
        data: {
          'due_date': '2026-12-28T00:00:00Z',
          'sources': {
            'details': [
              {'document_reviewed_name': 'Mengetahui'},
              {'document_reviewed_name': 'URS'},
              {'document_reviewed_name': 'SOP'},
              {'document_reviewed_name': 'Software'},
            ],
          },
        },
      );

      expect(bytes, isNotEmpty);
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });
  });
}
