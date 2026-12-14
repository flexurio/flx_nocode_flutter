import 'package:flx_nocode_flutter/features/data_table/models/inline_filter_config.dart';
import 'package:flx_nocode_flutter/features/data_table/screen/widgets/inline_filter.dart';
import 'package:flx_nocode_flutter/features/field/models/field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InlineFilterConfig', () {
    test('parses canonical nested schema correctly', () {
      final config = InlineFilterConfig.fromJson({
        'reference': 'period',
        'label': 'Periode',
        'type': 'date',
        'mode': 'year_month',
        'format': 'yyyy-MM',
        'width': 200,
        'clearable': true,
        'default': null,
        'query': {
          'operator': 'eq',
          'always_include': true,
          'empty_value': '',
        },
      });

      expect(config.reference, 'period');
      expect(config.label, 'Periode');
      expect(config.type, 'date');
      expect(config.mode, 'year_month');
      expect(config.format, 'yyyy-MM');
      expect(config.width, 200.0);
      expect(config.clearable, isTrue);
      expect(config.defaultValue, isNull);
      expect(config.query.operatorName, 'eq');
      expect(config.query.alwaysInclude, isTrue);
      expect(config.query.emptyValue, '');
    });

    test('maintains backward compatibility with legacy flat schema', () {
      final config = InlineFilterConfig.fromJson({
        'reference': 'period',
        'mode': 'year_month',
        'always_include': true,
        'default': '',
      });

      expect(config.clearable, isTrue);
      expect(config.defaultValue, isNull);
      expect(config.query.alwaysInclude, isTrue);
      expect(config.query.emptyValue, '');
    });

    test('respects clearable: false (bool or string)', () {
      expect(
        InlineFilterConfig.fromJson({'clearable': false}).clearable,
        isFalse,
      );
      expect(
        InlineFilterConfig.fromJson({'clearable': 'false'}).clearable,
        isFalse,
      );
    });
  });

  group('InlineFilter widget clearable behavior', () {
    final dateField = EntityField(
      reference: 'period',
      label: 'Period',
      type: 'date',
    );

    testWidgets('shows clear button on year_month when value is set and clears to null',
        (tester) async {
      String? lastValue = '2026-12';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InlineFilter(
              field: dateField,
              initialValue: '2026-12',
              config: const {
                'reference': 'period',
                'type': 'date',
                'mode': 'year_month',
                'clearable': true,
              },
              onChanged: (val) => lastValue = val,
            ),
          ),
        ),
      );

      final clearBtn = find.byWidgetPredicate(
        (w) =>
            w is Icon &&
            (w.icon == Icons.close ||
                w.icon == Icons.clear ||
                w.icon == Icons.close_rounded),
      );
      expect(clearBtn, findsOneWidget);

      await tester.tap(clearBtn);
      await tester.pump();

      expect(lastValue, isNull);
      expect(clearBtn, findsNothing);
    });

    testWidgets('hides clear button on year_month when clearable is false',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InlineFilter(
              field: dateField,
              initialValue: '2026-12',
              config: const {
                'reference': 'period',
                'type': 'date',
                'mode': 'year_month',
                'clearable': false,
              },
              onChanged: (_) {},
            ),
          ),
        ),
      );

      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Icon &&
              (w.icon == Icons.close ||
                  w.icon == Icons.clear ||
                  w.icon == Icons.close_rounded),
        ),
        findsNothing,
      );
    });
  });
}
