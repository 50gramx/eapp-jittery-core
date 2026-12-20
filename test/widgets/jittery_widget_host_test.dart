import 'package:eapp_jittery_core/eapp_jittery_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app({required Widget child}) => MaterialApp(
      home: Scaffold(body: SizedBox(width: 1280, height: 900, child: child)),
    );

Widget _tileText(BuildContext context, WidgetHostEntry entry) =>
    Center(child: Text('tile ${entry.id} ${entry.size.name}', key: Key('tile-${entry.id}')));

void main() {
  const entries = [
    WidgetHostEntry(id: 'EAIT27910', size: WidgetTileSize.small, app: 'org/portfolio'),
    WidgetHostEntry(id: 'EAIT27911', size: WidgetTileSize.tall, app: 'org/portfolio'),
    WidgetHostEntry(id: 'EAIT27912', size: WidgetTileSize.medium, app: 'org/portfolio'),
    WidgetHostEntry(id: 'EAIT27913', size: WidgetTileSize.large, app: 'org/portfolio'),
  ];

  testWidgets('the builder is called once per entry, in order, and the host builds no tile itself', (tester) async {
    final built = <String>[];
    await tester.pumpWidget(_app(
      child: JitteryWidgetHost(
        entries: entries,
        tileBuilder: (context, entry) {
          built.add(entry.id);
          return _tileText(context, entry);
        },
        child: const SizedBox(),
      ),
    ));
    expect(built, ['EAIT27910', 'EAIT27911', 'EAIT27912', 'EAIT27913']);
    expect(find.byKey(const Key('tile-EAIT27913')), findsOneWidget);
  });

  testWidgets('the dock follows the design language: carbon right, level left', (tester) async {
    Future<Align> dockOf(DesignSystem design) async {
      await tester.pumpWidget(_app(
        child: JitteryWidgetHost(
          design: design,
          entries: const [],
          tileBuilder: _tileText,
          child: const SizedBox(),
        ),
      ));
      return tester.widget<Align>(find.byKey(const Key('widget-host-dock')));
    }

    expect((await dockOf(DesignSystem.carbon)).alignment, Alignment.centerRight);
    expect((await dockOf(DesignSystem.level)).alignment, Alignment.centerLeft);
  });

  testWidgets('a per-device dock overrides the design language', (tester) async {
    await tester.pumpWidget(_app(
      child: JitteryWidgetHost(
        design: DesignSystem.carbon,
        dock: WidgetDock.left,
        entries: const [],
        tileBuilder: _tileText,
        child: const SizedBox(),
      ),
    ));
    expect(tester.widget<Align>(find.byKey(const Key('widget-host-dock'))).alignment, Alignment.centerLeft);
  });

  testWidgets('Needs you lists approval, running and failed items with their kind word and action', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_app(
      child: JitteryWidgetHost(
        entries: const [],
        tileBuilder: _tileText,
        needsYou: [
          const WidgetNeedItem(kind: WidgetNeedKind.approval, key: 'a1', app: 'Portfolio', text: 'Post the board?'),
          WidgetNeedItem(
            kind: WidgetNeedKind.failed,
            key: 'f1',
            app: 'Pay',
            text: 'Invoice did not send.',
            actionLabel: 'Retry',
            onAction: () => taps++,
          ),
          const WidgetNeedItem(kind: WidgetNeedKind.running, key: 'r1', app: 'Portfolio', text: 'Draft is still going.'),
        ],
        child: const SizedBox(),
      ),
    ));
    expect(find.text('Needs you'.toUpperCase()), findsOneWidget);
    expect(find.text('Approval · Portfolio'), findsOneWidget);
    expect(find.text('Failed · Pay'), findsOneWidget);
    expect(find.text('Running · Portfolio'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(taps, 1);
  });

  testWidgets('minimise shows a handle whose badge counts the Needs-you items, and tapping restores the drawer', (tester) async {
    final changes = <bool>[];
    await tester.pumpWidget(_app(
      child: JitteryWidgetHost(
        entries: const [],
        tileBuilder: _tileText,
        onMinimisedChanged: changes.add,
        needsYou: const [
          WidgetNeedItem(kind: WidgetNeedKind.approval, key: 'a1', app: 'Portfolio', text: 'One'),
          WidgetNeedItem(kind: WidgetNeedKind.failed, key: 'f1', app: 'Pay', text: 'Two'),
        ],
        child: const SizedBox(),
      ),
    ));
    expect(find.text('Tiles'.toUpperCase()), findsOneWidget);

    await tester.tap(find.byTooltip('Minimise'));
    await tester.pump();
    expect(changes, [true]);
    expect(find.text('Tiles'.toUpperCase()), findsNothing);
    expect(find.byKey(const Key('widget-host-badge')), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('widget-host-handle')));
    await tester.pump();
    expect(changes, [true, false]);
    expect(find.text('Tiles'.toUpperCase()), findsOneWidget);
  });

  testWidgets('a minimised handle with nothing needing the person shows no badge', (tester) async {
    await tester.pumpWidget(_app(
      child: JitteryWidgetHost(
        entries: const [],
        tileBuilder: _tileText,
        initiallyMinimised: true,
        child: const SizedBox(),
      ),
    ));
    expect(find.byKey(const Key('widget-host-badge')), findsNothing);
    expect(find.byKey(const Key('widget-host-handle')), findsOneWidget);
  });

  test('badge count is the number of items that need the person', () {
    expect(JitteryWidgetHost.badgeCountFor(const []), 0);
    expect(
      JitteryWidgetHost.badgeCountFor(const [
        WidgetNeedItem(kind: WidgetNeedKind.running, key: 'r', app: 'a', text: 't'),
      ]),
      1,
    );
  });
}
