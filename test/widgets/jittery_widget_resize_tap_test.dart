import 'package:eapp_jittery_core/eapp_jittery_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app({required Widget child}) => MaterialApp(
      home: Scaffold(body: SizedBox(width: 1280, height: 900, child: child)),
    );

void main() {
  testWidgets('the resize control cycles a tile through the sizes it allows', (tester) async {
    final sizesSeen = <String, WidgetTileSize>{};
    await tester.pumpWidget(_app(
      child: JitteryWidgetHost(
        entries: const [
          WidgetHostEntry(
            id: 'EAIT27910',
            size: WidgetTileSize.small,
            sizes: [WidgetTileSize.small, WidgetTileSize.medium, WidgetTileSize.tall],
          ),
          WidgetHostEntry(id: 'EAIT27911', size: WidgetTileSize.large),
        ],
        tileBuilder: (context, entry) {
          sizesSeen[entry.id] = entry.size;
          return Center(child: Text('tile ${entry.size.name}'));
        },
        child: const SizedBox(),
      ),
    ));
    expect(sizesSeen['EAIT27910'], WidgetTileSize.small);
    // A tile with one size gets no resize control.
    expect(find.byKey(const Key('resize-EAIT27911')), findsNothing);

    await tester.tap(find.byKey(const Key('resize-EAIT27910')));
    await tester.pump();
    expect(sizesSeen['EAIT27910'], WidgetTileSize.medium);
    await tester.tap(find.byKey(const Key('resize-EAIT27910')));
    await tester.pump();
    expect(sizesSeen['EAIT27910'], WidgetTileSize.tall);
    await tester.tap(find.byKey(const Key('resize-EAIT27910')));
    await tester.pump();
    expect(sizesSeen['EAIT27910'], WidgetTileSize.small, reason: 'wraps back to the first size');
  });

  testWidgets('a tappable tile calls onTap; a tile without onTap is not tappable', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_app(
      child: Column(children: [
        SizedBox(
          height: 118,
          width: 400,
          child: JitteryWidgetTile(
            label: 'Your gram',
            value: 'Running',
            size: WidgetTileSize.medium,
            level: WidgetLevel.ok,
            onTap: () => taps++,
          ),
        ),
        const SizedBox(
          height: 118,
          width: 200,
          child: JitteryWidgetTile(label: 'Plain', value: '1', size: WidgetTileSize.small),
        ),
      ]),
    ));
    expect(find.byKey(const Key('widget-tile-tap')), findsOneWidget);
    await tester.tap(find.text('Running'));
    expect(taps, 1);
  });
}
