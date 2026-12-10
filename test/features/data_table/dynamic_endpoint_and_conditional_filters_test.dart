import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flx_core_flutter/flx_core_flutter.dart';
import 'package:flx_nocode_flutter/flx_nocode_flutter.dart';
import 'package:flx_nocode_flutter/src/app/model/entity_custom_query/entity_custom_query_bloc.dart';
import 'package:flx_nocode_flutter/src/app/model/filter.dart';
import 'package:mocktail/mocktail.dart';

class _MockEntityCustomRepository extends Mock
    implements EntityCustomRepository {}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    registerFallbackValue(PageOptions<Map<String, dynamic>>.empty());
  });

  setUp(() {
    flavorConfig = FlavorConfig(
      companyId: 'test',
      companyName: 'Test',
      companyPhone: '123',
      companyWebsite: 'test.com',
      companyAddress: 'Test Address',
      apiUrl: 'https://api.example.com',
      color: Colors.blue,
      colorSoft: Colors.lightBlue,
      backgroundLoginPage: '',
      applicationConfig: null,
    );
  });

  group('Filter & FilterOption models', () {
    test('Filter.sendAsParam defaults to true and preserves value in copyWith',
        () {
      final f1 = Filter(reference: 'period', value: '2026-12');
      expect(f1.sendAsParam, isTrue);

      final f2 = Filter(
        reference: 'process_type',
        value: 'PENGAJUAN',
        sendAsParam: false,
      );
      expect(f2.sendAsParam, isFalse);
      expect(f2.copyWith(value: 'REALISASI').sendAsParam, isFalse);
      expect(f2.copyWith(sendAsParam: true).sendAsParam, isTrue);
    });

    test('FilterOption evaluates declarative Rule (visible_if) and JS strings',
        () {
      final ruleFilter = FilterOption.fromJson({
        'reference': 'settlement_type',
        'send_as_param': false,
        'clearable': false,
        'reset_page_on_change': true,
        'visible_if': {
          'all': [
            {
              'field': 'filters.process_type',
              'op': '=',
              'value': 'PENYELESAIAN',
            },
          ],
        },
      });

      expect(ruleFilter.sendAsParam, isFalse);
      expect(ruleFilter.clearable, isFalse);
      expect(ruleFilter.resetPageOnChange, isTrue);
      expect(ruleFilter.resetWhenHidden, isTrue);

      expect(
        ruleFilter.isVisible({
          'filters': {'process_type': 'PENGAJUAN'},
        }),
        isFalse,
      );
      expect(
        ruleFilter.isVisible({
          'filters': {'process_type': 'PENYELESAIAN'},
        }),
        isTrue,
      );

      final jsFilter = FilterOption.fromJson({
        'reference': 'sub_type',
        'exclude_from_query': true,
        'visibilityCondition': "{{ filters.process_type == 'PENYELESAIAN' }}",
      });
      expect(jsFilter.sendAsParam, isFalse);
      expect(
        jsFilter.isVisible({
          'filters': {'process_type': 'REALISASI'},
        }),
        isFalse,
      );
      expect(
        jsFilter.isVisible({
          'filters': {'process_type': 'PENYELESAIAN'},
        }),
        isTrue,
      );
    });

    test('FilterOption.toSyntheticField handles inline options and value_labels',
        () {
      final legacy = FilterOption.fromJson('period');
      expect(legacy.toSyntheticField(), isNull);

      final withOptions = FilterOption.fromJson({
        'reference': 'process_type',
        'label': 'Type',
        'type': 'select',
        'options': [
          {'value': 'PENGAJUAN', 'label': 'Pengajuan'},
          {'value': 'REALISASI', 'label': 'Realisasi'},
        ],
      });
      final field = withOptions.toSyntheticField();
      expect(field, isNotNull);
      expect(field!.label, 'Type');
      expect(field.valueLabels, {
        'PENGAJUAN': 'Pengajuan',
        'REALISASI': 'Realisasi',
      });
    });
  });

  group('BackendEndpoint.urlVariants & resolveUrl', () {
    test('resolves matching url_variants and falls back to default url', () {
      final endpoint = BackendEndpoint.fromJson({
        'method': 'GET',
        'url': 'https://api.example.com/lbb_process_numbers',
        'url_variants': [
          {
            'when': {
              'all': [
                {
                  'field': 'filters.process_type',
                  'op': '=',
                  'value': 'REALISASI',
                },
              ],
            },
            'url': 'https://api.example.com/lbb_process_realizations',
            'mock_data': {
              'total_data': 1,
              'data': [
                {'id': 10, 'number': 'REAL-001'},
              ],
            },
          },
          {
            'when': {
              'all': [
                {
                  'field': 'filters.process_type',
                  'op': '=',
                  'value': 'PENYELESAIAN',
                },
                {
                  'field': 'filters.settlement_type',
                  'op': '=',
                  'value': 'HO_TO_AREA',
                },
              ],
            },
            'url':
                'https://api.example.com/lbb_process_settlement_ho_to_areas',
          },
          {
            'when': "filters.process_type == 'PENYELESAIAN'",
            'url':
                'https://api.example.com/lbb_process_settlement_area_to_hos',
          },
        ],
      });

      expect(
        endpoint.resolveUrl({
          'filters': {'process_type': 'PENGAJUAN'},
        }),
        'https://api.example.com/lbb_process_numbers',
      );
      expect(
        endpoint.resolveUrl({
          'filters': {'process_type': 'REALISASI'},
        }),
        'https://api.example.com/lbb_process_realizations',
      );
      expect(
        endpoint.resolveUrl({
          'filters': {
            'process_type': 'PENYELESAIAN',
            'settlement_type': 'HO_TO_AREA',
          },
        }),
        'https://api.example.com/lbb_process_settlement_ho_to_areas',
      );
      expect(
        endpoint.resolveUrl({
          'filters': {
            'process_type': 'PENYELESAIAN',
            'settlement_type': 'AREA_TO_HO',
          },
        }),
        'https://api.example.com/lbb_process_settlement_area_to_hos',
      );
    });

    test('preserves static endpoint behavior when url_variants is omitted', () {
      final endpoint = BackendEndpoint.fromJson({
        'method': 'GET',
        'url': 'https://api.example.com/banks',
      });
      expect(endpoint.urlVariants, isEmpty);
      expect(endpoint.resolveUrl(), 'https://api.example.com/banks');
    });
  });

  group('EntityCustomQueryBloc dynamic url & send_as_param', () {
    late _MockEntityCustomRepository mockRepo;

    setUp(() {
      mockRepo = _MockEntityCustomRepository();
      EntityCustomRepository.instance = mockRepo;
    });

    test('excludes sendAsParam=false from filterMap and resolves url_variants',
        () async {
      String? capturedPath;
      Map<String, dynamic>? capturedFilterMap;
      PageOptions<Map<String, dynamic>>? capturedPageOptions;

      when(
        () => mockRepo.fetch(
          accessToken: any(named: 'accessToken'),
          pageOptions: any(named: 'pageOptions'),
          method: any(named: 'method'),
          path: any(named: 'path'),
          filterMap: any(named: 'filterMap'),
          headers: any(named: 'headers'),
          cachedDurationSeconds: any(named: 'cachedDurationSeconds'),
          mockEnabled: any(named: 'mockEnabled'),
          mockData: any(named: 'mockData'),
        ),
      ).thenAnswer((invocation) async {
        capturedPath = invocation.namedArguments[#path] as String?;
        capturedFilterMap =
            invocation.namedArguments[#filterMap] as Map<String, dynamic>?;
        capturedPageOptions = invocation.namedArguments[#pageOptions]
            as PageOptions<Map<String, dynamic>>?;
        return capturedPageOptions!.copyWith(data: const [], totalRows: 0);
      });

      final bloc = EntityCustomQueryBloc();
      final variants = [
        BackendUrlVariant.fromJson({
          'when': {
            'all': [
              {
                'field': 'filters.process_type',
                'op': '=',
                'value': 'REALISASI',
              },
            ],
          },
          'url': 'https://api.example.com/lbb_process_realizations',
        }),
      ];

      bloc.add(
        EntityCustomQueryEvent.fetch(
          method: 'GET',
          url: 'https://api.example.com/lbb_process_numbers',
          urlVariants: variants,
          cachedDurationSeconds: null,
          pageOptions: PageOptions<Map<String, dynamic>>.empty().copyWith(page: 3),
          filters: [
            Filter(reference: 'period', value: '2026-12'),
            Filter(
              reference: 'process_type',
              value: 'REALISASI',
              sendAsParam: false,
            ),
          ],
        ),
      );

      await bloc.stream.firstWhere(
        (s) => s.maybeWhen(loaded: (_) => true, orElse: () => false),
      );

      expect(capturedPath, 'https://api.example.com/lbb_process_realizations');
      expect(capturedFilterMap, {'period.eq': '2026-12'});
      expect(capturedFilterMap!.containsKey('process_type.eq'), isFalse);
      expect(capturedPageOptions!.page, 3);

      // Now trigger with resetPage: true and verify page resets to 1 and JS interpolation works
      bloc.add(
        EntityCustomQueryEvent.fetch(
          method: 'GET',
          url: 'https://api.example.com/{{ filters.resource }}',
          cachedDurationSeconds: null,
          resetPage: true,
          filters: [
            Filter(reference: 'period', value: '2026-12'),
            Filter(
              reference: 'resource',
              value: 'lbb_process_numbers',
              sendAsParam: false,
            ),
          ],
        ),
      );

      await bloc.stream.firstWhere(
        (s) => s.maybeWhen(loaded: (_) => true, orElse: () => false),
      );

      expect(capturedPath, 'https://api.example.com/lbb_process_numbers');
      expect(capturedFilterMap, {'period.eq': '2026-12'});
      expect(capturedPageOptions!.page, 1);

      await bloc.close();
    });
  });

  group('MenuDataTableCustom conditional inline filters & dynamic endpoint', () {
    late _MockEntityCustomRepository mockRepo;

    setUp(() {
      mockRepo = _MockEntityCustomRepository();
      EntityCustomRepository.instance = mockRepo;
    });

    EntityCustom buildLbbEntity() {
      return EntityCustom.fromJson({
        'id': 'lbb_process_numbers',
        'label': 'LBB Process Numbers',
        'description': 'Dynamic endpoint switching LBB table',
        'fields': [
          {
            'label': 'Period',
            'reference': 'period',
            'type': 'text',
          },
          {
            'label': 'Type',
            'reference': 'process_type',
            'type': 'select',
            'value_labels': {
              'PENGAJUAN': 'Pengajuan',
              'REALISASI': 'Realisasi',
              'PENYELESAIAN': 'Penyelesaian',
            },
            'hide_in_table': true,
            'hide_in_form': true,
          },
          {
            'label': 'Settlement Type',
            'reference': 'settlement_type',
            'type': 'select',
            'value_labels': {
              'AREA_TO_HO': 'Area To HO',
              'HO_TO_AREA': 'HO To Area',
            },
            'hide_in_table': true,
            'hide_in_form': true,
          },
          {
            'label': 'Process No',
            'reference': 'process_no',
            'type': 'text',
          },
        ],
        'layout_table': {
          'process_no': 12,
          'period': 12,
        },
        'backend': {
          'read_all': {
            'method': 'GET',
            'url': 'https://api.example.com/lbb_process_numbers',
            'url_variants': [
              {
                'when': {
                  'all': [
                    {
                      'field': 'filters.process_type',
                      'op': '=',
                      'value': 'REALISASI',
                    },
                  ],
                },
                'url': 'https://api.example.com/lbb_process_realizations',
              },
              {
                'when': {
                  'all': [
                    {
                      'field': 'filters.process_type',
                      'op': '=',
                      'value': 'PENYELESAIAN',
                    },
                    {
                      'field': 'filters.settlement_type',
                      'op': '=',
                      'value': 'HO_TO_AREA',
                    },
                  ],
                },
                'url':
                    'https://api.example.com/lbb_process_settlement_ho_to_areas',
              },
              {
                'when': {
                  'all': [
                    {
                      'field': 'filters.process_type',
                      'op': '=',
                      'value': 'PENYELESAIAN',
                    },
                  ],
                },
                'url':
                    'https://api.example.com/lbb_process_settlement_area_to_hos',
              },
            ],
          },
        },
        'filters': [
          {
            'reference': 'period',
            'always_include': true,
            'default': '2026-12',
          },
          {
            'reference': 'process_type',
            'send_as_param': false,
            'default': 'PENGAJUAN',
            'clearable': false,
          },
          {
            'reference': 'settlement_type',
            'send_as_param': false,
            'default': 'AREA_TO_HO',
            'clearable': false,
            'visible_if': {
              'all': [
                {
                  'field': 'filters.process_type',
                  'op': '=',
                  'value': 'PENYELESAIAN',
                },
              ],
            },
          },
        ],
        'hide_row_actions': true,
        'freeze_first_column': false,
        'freeze_last_column': false,
        'freezed_column': false,
      });
    }

    testWidgets(
      'hides conditional sub-filter initially, reveals on PENYELESAIAN, switches endpoint, and resets when hidden',
      (tester) async {
        final requests = <({String path, Map<String, dynamic> params})>[];

        when(
          () => mockRepo.fetch(
            accessToken: any(named: 'accessToken'),
            pageOptions: any(named: 'pageOptions'),
            method: any(named: 'method'),
            path: any(named: 'path'),
            filterMap: any(named: 'filterMap'),
            headers: any(named: 'headers'),
            cachedDurationSeconds: any(named: 'cachedDurationSeconds'),
            mockEnabled: any(named: 'mockEnabled'),
            mockData: any(named: 'mockData'),
          ),
        ).thenAnswer((invocation) async {
          final path = invocation.namedArguments[#path] as String;
          final params = Map<String, dynamic>.from(
            invocation.namedArguments[#filterMap] as Map<String, dynamic>,
          );
          final pageOpts = invocation.namedArguments[#pageOptions]
              as PageOptions<Map<String, dynamic>>;
          requests.add((path: path, params: params));
          return pageOpts.copyWith(
            data: [
              {'process_no': 'DOC-${requests.length}', 'period': '2026-12'},
            ],
            totalRows: 1,
          );
        });

        await tester.binding.setSurfaceSize(const Size(1400, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MenuDataTableCustom.prepare(
                entity: buildLbbEntity(),
                embedded: false,
                bypassPermission: true,
                parentData: const [],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Initial load: PENGAJUAN -> default URL, settlement_type hidden, routing filters excluded
        expect(requests.length, 1);
        expect(requests.last.path, 'https://api.example.com/lbb_process_numbers');
        expect(requests.last.params, {'period.eq': '2026-12'});
        expect(find.byKey(const ValueKey('filter_process_type')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('filter_settlement_type')),
          findsNothing,
        );
        // Routing filters (send_as_param: false) must not appear as redundant context badges
        expect(find.text('Type: PENGAJUAN'), findsNothing);

        // Select PENYELESAIAN in process_type dropdown
        await tester.tap(find.byKey(const ValueKey('filter_process_type')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Penyelesaian').last);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('filter_settlement_type')),
          findsOneWidget,
        );
        expect(requests.length, 2);
        expect(
          requests.last.path,
          'https://api.example.com/lbb_process_settlement_area_to_hos',
        );
        expect(requests.last.params, {'period.eq': '2026-12'});

        // Switch settlement_type to HO_TO_AREA
        await tester.tap(find.byKey(const ValueKey('filter_settlement_type')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('HO To Area').last);
        await tester.pumpAndSettle();

        expect(requests.length, 3);
        expect(
          requests.last.path,
          'https://api.example.com/lbb_process_settlement_ho_to_areas',
        );

        // Switch process_type to REALISASI -> hides settlement_type & switches endpoint
        await tester.tap(find.byKey(const ValueKey('filter_process_type')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Realisasi').last);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('filter_settlement_type')),
          findsNothing,
        );
        expect(requests.length, 4);
        expect(
          requests.last.path,
          'https://api.example.com/lbb_process_realizations',
        );

        // FilterButton badge count should only count sendAsParam=true filters (period=1),
        // not routing filters (process_type=REALISASI).
        final badge = tester.widget<Badge>(find.byType(Badge).first);
        expect((badge.label as Text?)?.data, '1');
      },
    );
  });
}
