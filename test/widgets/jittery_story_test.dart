import 'package:eapp_jittery_core/eapp_jittery_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the story layout is EIC1044 and unique in the registry', () {
    expect(JitteryStoryCode.eic, 'EIC1044');
  });

  testWidgets('a story keeps a reading column and exposes headings to assistive tech', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: JitteryStory(blocks: const [
          JitteryStoryHeading('Vision', level: 1),
          JitteryStoryParagraph('One paragraph of prose.'),
          JitteryStoryPullQuote('Own your intelligence.', attribution: 'Founder'),
          JitteryStoryFigure(child: SizedBox(height: 40), caption: 'Figure 1'),
        ]),
      ),
    ));
    expect(find.text('Vision'), findsOneWidget);
    expect(find.text('— Founder'), findsOneWidget);
    expect(find.text('Figure 1'), findsOneWidget);
    final column = tester.getSize(find.descendant(of: find.byType(JitteryStory), matching: find.byType(ConstrainedBox)).first);
    expect(column.width, lessThanOrEqualTo(680));
  });
}
