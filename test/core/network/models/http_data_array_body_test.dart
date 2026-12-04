import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flx_nocode_flutter/core/network/models/http_data.dart';
import 'package:flx_nocode_flutter/features/layout_form/domain/form_submit_workflow.dart';
import 'package:flx_nocode_flutter/src/app/model/configuration.dart';
import 'package:flx_nocode_flutter/src/app/resource/entity_custom.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

class _RecordingHttpExecutor implements HttpExecutor {
  final List<HttpData> captured = [];
  final Object? responseData;

  _RecordingHttpExecutor({this.responseData = const <dynamic>[]});

  @override
  Future<HttpResult> execute(HttpData request) async {
    captured.add(request);
    return HttpResult(status: 201, data: responseData);
  }
}

void main() {
  setUpAll(() {
    Configuration.instance = Configuration.empty();
  });

  group('HttpData array body support', () {
    test('fromJson parses top-level List body and normalizes nested maps', () {
      final http = HttpData.fromJson({
        'method': 'POST',
        'url': '{{ backend_host }}/transaction-journal-accountings',
        'headers': {'Content-Type': 'application/json'},
        'body': [
          {
            'department_id': 'GMF',
            'chart_of_account_id': '40320',
            'debit': 0.01,
            'credit': 0,
            'tb': false,
            'release_date': null,
          },
        ],
        'use_form_data': false,
      });

      expect(http.body, isA<List<dynamic>>());
      expect(http.hasBody, isTrue);
      expect(http.bodyAsList, hasLength(1));
      expect(http.bodyAsMap, isEmpty);
      expect((http.bodyAsList.first as Map)['department_id'], 'GMF');
      expect((http.bodyAsList.first as Map)['debit'], 0.01);
      expect(http.toJson()['body'], isA<List<dynamic>>());
    });

    test('fromJson preserves null->empty map default and string templates', () {
      final emptyHttp = HttpData.fromJson({
        'method': 'GET',
        'url': 'https://api.example.com/items',
      });
      expect(emptyHttp.body, isA<Map<String, dynamic>>());
      expect(emptyHttp.hasBody, isFalse);

      final templateHttp = HttpData.fromJson({
        'method': 'POST',
        'url': 'https://api.example.com/batch',
        'body': '{{ vars.journal_payload }}',
      });
      expect(templateHttp.body, '{{ vars.journal_payload }}');
      expect(templateHttp.hasBody, isTrue);
    });

    test('fromJson throws FormatException for unsupported root body types', () {
      expect(
        () => HttpData.fromJson({
          'method': 'POST',
          'url': 'https://api.example.com/invalid',
          'body': 12345,
        }),
        throwsFormatException,
      );
    });

    test('toRequestConfig interpolates List body and nested elements', () {
      final http = HttpData.fromJson({
        'method': 'POST',
        'url': 'https://api.example.com/journals',
        'headers': {'Content-Type': 'application/json'},
        'body': [
          {
            'transaction_no': '{{ row_no }}',
            'unique': ' : {{ row_no }}',
            'debit': 0.01,
            'meta': {'tag': '{{ tag }}'},
          },
        ],
      });

      final config = http.toRequestConfig({
        'row_no': 'FSG/01/26070001',
        'tag': 'LBB',
      });

      expect(config.body, isA<List<dynamic>>());
      final list = config.body as List<dynamic>;
      expect(list, hasLength(1));
      final item = list.first as Map<String, dynamic>;
      expect(item['transaction_no'], 'FSG/01/26070001');
      expect(item['unique'], ' : FSG/01/26070001');
      expect(item['debit'], 0.01);
      expect((item['meta'] as Map)['tag'], 'LBB');
    });

    test('toRequestConfigMultiple supports List body and selected array expr',
        () {
      final http = HttpData.fromJson({
        'method': 'POST',
        'url': 'https://api.example.com/batch',
        'body': '{{ selected }}',
      });

      final config = http.toRequestConfigMultiple([
        {'id': 1, 'code': 'A'},
        {'id': 2, 'code': 'B'},
      ]);

      expect(config.body, isA<List<dynamic>>());
      expect(config.body, hasLength(2));
      expect((config.body as List).first['code'], 'A');
    });
  });

  group('HttpAction array body execution', () {
    test('resolves top-level JSON Array body while preserving native types',
        () async {
      final executor = _RecordingHttpExecutor(
        responseData: [
          {'id': 101, 'status': 'created'}
        ],
      );

      final action = HttpAction.fromJson({
        'type': 'http',
        'name': 'create_journal',
        'http': {
          'method': 'POST',
          'url': 'https://api.example.com/transaction-journal-accountings',
          'headers': {
            'Authorization': 'Bearer {{ vars.token }}',
            'Content-Type': 'application/json',
          },
          'body': [
            {
              'department_id': '{{ form.department_id }}',
              'chart_of_account_id': '{{ form.chart_of_account_id }}',
              'debit': '{{ Number(form.debit || 0) }}',
              'credit': '{{ Number(form.credit || 0) }}',
              'transaction_no': '{{ form.transaction_no }}',
              'transaction_date': '{{ form.transaction_date }}T00:00:00Z',
              'unique': ' : {{ form.transaction_no }}',
              'value': "{{ Number(form.debit || 0) > 0 ? 'D' : 'C' }}",
              'description': '{{ form.description }}',
              'trans': 'FS',
              'tb': false,
              'budget_type_id': '{{ Number(form.budget_type_id || 0) }}',
              'release_date': null,
            },
          ],
          'use_form_data': false,
        },
      });

      final ctx = WorkflowContext(
        form: {
          'department_id': 'GMF',
          'chart_of_account_id': '40320',
          'debit': '0.01',
          'credit': 0,
          'transaction_no': 'FSG/01/26070001',
          'transaction_date': '2026-07-16',
          'description': 'sample journal description',
          'budget_type_id': 0,
        },
        vars: {'token': 'jwt_123'},
        auth: const AuthContext(permissions: []),
        httpExecutor: executor,
      );

      await action.execute(ctx, NoopUiBridge());

      expect(executor.captured, hasLength(1));
      final sent = executor.captured.first;
      expect(sent.body, isA<List<dynamic>>());

      final payload = sent.bodyAsList;
      expect(payload, hasLength(1));
      final entry = payload.first as Map<String, dynamic>;
      expect(entry['department_id'], 'GMF');
      expect(entry['chart_of_account_id'], '40320');
      expect(entry['debit'], 0.01);
      expect(entry['credit'], 0);
      expect(entry['transaction_date'], '2026-07-16T00:00:00Z');
      expect(entry['unique'], ' : FSG/01/26070001');
      expect(entry['value'], 'D');
      expect(entry['trans'], 'FS');
      expect(entry['tb'], isFalse);
      expect(entry['budget_type_id'], 0);
      expect(entry['release_date'], isNull);
    });

    test('supports dynamic array built via set_var + loop + append_var',
        () async {
      final executor = _RecordingHttpExecutor(responseData: {'ok': true});
      final definition = WorkflowDefinition.fromJson({
        'type': 'workflow',
        'actions': [
          {'type': 'set_var', 'key': 'journal_payload', 'value': []},
          {
            'type': 'loop',
            'items': '{{ form.rows }}',
            'item_var': 'row',
            'actions': [
              {
                'type': 'append_var',
                'key': 'journal_payload',
                'value': {
                  'department_id': '{{ vars.row.dept }}',
                  'debit': '{{ Number(vars.row.amount || 0) }}',
                  'tb': false,
                },
              },
            ],
          },
          {
            'type': 'http',
            'name': 'batch_journal',
            'http': {
              'method': 'POST',
              'url': 'https://api.example.com/transaction-journal-accountings',
              'body': '{{ vars.journal_payload }}',
              'use_form_data': false,
            },
          },
        ],
      });

      final ctx = WorkflowContext(
        form: {
          'rows': [
            {'dept': 'GMF', 'amount': '100.5'},
            {'dept': 'FIN', 'amount': '250'},
          ],
        },
        auth: const AuthContext(permissions: []),
        httpExecutor: executor,
      );

      final result = await WorkflowExecutor(definition).run(ctx);
      expect(result.isSuccess, isTrue);
      expect(executor.captured, hasLength(1));

      final payload = executor.captured.first.bodyAsList;
      expect(payload, hasLength(2));
      expect((payload[0] as Map)['department_id'], 'GMF');
      expect((payload[0] as Map)['debit'], 100.5);
      expect((payload[1] as Map)['department_id'], 'FIN');
      expect((payload[1] as Map)['debit'], 250);
    });

    test('throws WorkflowExecutionException when use_form_data is true for array',
        () async {
      final executor = _RecordingHttpExecutor();
      final action = HttpAction.fromJson({
        'type': 'http',
        'name': 'invalid_multipart_array',
        'http': {
          'method': 'POST',
          'url': 'https://api.example.com/journals',
          'body': [
            {'a': 1}
          ],
          'use_form_data': true,
        },
      });

      final ctx = WorkflowContext(
        form: const {},
        auth: const AuthContext(permissions: []),
        httpExecutor: executor,
      );

      await expectLater(
        () => action.execute(ctx, NoopUiBridge()),
        throwsA(isA<WorkflowExecutionException>()),
      );
      expect(executor.captured, isEmpty);
    });

    test('throws WorkflowExecutionException when body resolves to scalar',
        () async {
      final executor = _RecordingHttpExecutor();
      final action = HttpAction.fromJson({
        'type': 'http',
        'name': 'invalid_scalar_body',
        'http': {
          'method': 'POST',
          'url': 'https://api.example.com/journals',
          'body': '{{ Number(form.amount) }}',
        },
      });

      final ctx = WorkflowContext(
        form: const {'amount': 42},
        auth: const AuthContext(permissions: []),
        httpExecutor: executor,
      );

      await expectLater(
        () => action.execute(ctx, NoopUiBridge()),
        throwsA(isA<WorkflowExecutionException>()),
      );
    });
  });

  group('EntityCustomRepository.modify with array payloads', () {
    test('sends List body and accepts List response', () async {
      final mockDio = _MockDio();
      final repo = EntityCustomRepository(dio: mockDio, onUnauthorized: () {});

      final requestPayload = [
        {'department_id': 'GMF', 'debit': 0.01, 'tb': false},
      ];
      final responsePayload = [
        {'id': 1, 'department_id': 'GMF'},
      ];

      when(() => mockDio.post<dynamic>(
            'https://api.example.com/transaction-journal-accountings',
            data: any(named: 'data'),
            options: any(named: 'options'),
          )).thenAnswer((invocation) async {
        return Response<dynamic>(
          requestOptions: RequestOptions(
            path: 'https://api.example.com/transaction-journal-accountings',
          ),
          data: responsePayload,
          statusCode: 201,
        );
      });

      final response = await repo.modify(
        accessToken: 'token_abc',
        path: 'https://api.example.com/transaction-journal-accountings',
        method: 'POST',
        data: requestPayload,
      );

      expect(response.statusCode, 201);
      expect(response.data, isA<List<dynamic>>());
      verify(() => mockDio.post<dynamic>(
            'https://api.example.com/transaction-journal-accountings',
            data: requestPayload,
            options: any(named: 'options'),
          )).called(1);
    });

    test('rejects useFormData=true when data is a List', () async {
      final mockDio = _MockDio();
      final repo = EntityCustomRepository(dio: mockDio, onUnauthorized: () {});

      await expectLater(
        () => repo.modify(
          accessToken: 'token_abc',
          path: 'https://api.example.com/journals',
          method: 'POST',
          data: [
            {'a': 1}
          ],
          useFormData: true,
        ),
        throwsArgumentError,
      );
    });
  });
}
