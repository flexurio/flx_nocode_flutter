import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flx_nocode_flutter/core/network/models/http_data_array_body.widgetbook.dart';
import 'package:flx_nocode_flutter/src/app/model/configuration.dart';

void main() {
  setUpAll(() {
    Configuration.instance = Configuration.empty();
  });

  testWidgets(
      'HttpDataArrayBodyShowcase executes single-entry and batch array workflows',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HttpDataArrayBodyShowcase(),
      ),
    );

    expect(find.text('HttpData JSON Array Body (Issue #21)'), findsOneWidget);

    await tester.tap(find.text('Execute Workflow'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('201 Created (1 item)'),
      findsOneWidget,
    );
    expect(find.textContaining('"department_id": "GMF"'), findsOneWidget);
    expect(find.textContaining('"debit": 0.01'), findsOneWidget);

    // Switch to dynamic batch mode (set_var + loop + append_var)
    await tester.tap(
      find.text(
        'Dynamic Batch Mode (loop + append_var -> body: "{{ vars.journal_payload }}")',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Execute Workflow'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('201 Created (2 item)'),
      findsOneWidget,
    );
    expect(find.textContaining('"chart_of_account_id": "10101"'), findsOneWidget);
  });
}
