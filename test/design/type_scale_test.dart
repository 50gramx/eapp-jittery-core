import 'package:eapp_jittery_core/eapp_jittery_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('figure and numeric cells use tabular numerals; text cells do not', () {
    expect(JitteryType.figure().fontFeatures, contains(const FontFeature.tabularFigures()));
    expect(JitteryType.cell(numeric: true).fontFeatures, contains(const FontFeature.tabularFigures()));
    expect(JitteryType.cell().fontFeatures, isNull);
  });

  test('roles map to the kit sizes', () {
    expect(JitteryType.caption().fontSize, JitteryTypeSize.caption);
    expect(JitteryType.body().fontSize, JitteryTypeSize.body);
    expect(JitteryType.figure().fontSize, JitteryTypeSize.figure);
  });

  testWidgets('dense surfaces cap the OS text scale at 2x', (tester) async {
    late double seen;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(3)),
        child: Builder(
          builder: (context) => JitteryTextScale.capped(
            context,
            child: Builder(builder: (inner) {
              seen = MediaQuery.textScalerOf(inner).scale(1);
              return const SizedBox();
            }),
          ),
        ),
      ),
    );
    expect(seen, 2.0);
  });
}
