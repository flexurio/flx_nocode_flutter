import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flx_core_flutter/flx_core_flutter.dart' hide TColumn;
import 'package:flx_nocode_flutter/core/utils/js/js_eval_flutter_js.dart';
import 'package:flx_nocode_flutter/features/component/screen/widgets/component.dart';
import 'package:flx_nocode_flutter/flx_nocode_flutter.dart';
import 'package:get/get.dart';
import 'package:mocktail/mocktail.dart';

class MockHttpRequestExecutor extends Mock implements HttpRequestExecutor {}

class FakeHttpRequestConfig extends Fake implements HttpRequestConfig {}

void main() {
  late MockHttpRequestExecutor mockExecutor;

  setUpAll(() {
    registerFallbackValue(FakeHttpRequestConfig());
  });

  setUp(() {
    Get.testMode = true;
    Configuration.instance = Configuration.empty();
    mockExecutor = MockHttpRequestExecutor();
    Get.put<HttpRequestExecutor>(mockExecutor);
  });

  tearDown(() {
    Get.reset();
    disposeJsRuntime();
  });

  testWidgets('ComponentTable passes freezeLastColumn to YuhuTable',
      (tester) async {
    when(() => mockExecutor.execute(any())).thenAnswer(
      (_) async => HttpRequestResult.success(
        statusCode: 200,
        data: {
          'data': [
            {'name': 'Doc A'},
          ],
        },
      ),
    );

    final component = ComponentTable(
      id: 'test_table_freeze',
      columns: [
        TColumn(header: 'Document', body: 'name', width: 200),
      ],
      freezeLastColumn: true,
      http: HttpData(
        method: 'GET',
        url: 'http://api.com/docs',
        headers: {},
        body: {},
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: component.toWidget(data: {}),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final yuhuTable = tester.widget<YuhuTable<JsonMap>>(
      find.byType(YuhuTable<JsonMap>),
    );
    expect(yuhuTable.freezeFirstColumn, false);
    expect(yuhuTable.freezeLastColumn, true);
  });
}
