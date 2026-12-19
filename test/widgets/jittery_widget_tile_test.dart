import 'package:eapp_jittery_core/eapp_jittery_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  test('carbon docks right, level docks left; the drawer follows the design language', () {
    expect(WidgetTokens.forDesign(DesignSystem.carbon).dock, WidgetDock.right);
    expect(WidgetTokens.forDesign(DesignSystem.level).dock, WidgetDock.left);
  });

  test('radius and surface come from the tokens, so the two languages differ', () {
    expect(WidgetTokens.forDesign(DesignSystem.carbon).radius, 4);
    expect(WidgetTokens.forDesign(DesignSystem.level).radius, 18);
    expect(
      WidgetTokens.forDesign(DesignSystem.carbon).surface,
      isNot(WidgetTokens.forDesign(DesignSystem.level).surface),
    );
  });

  test('each status level has its own colour in each language', () {
    for (final t in [WidgetTokens.carbon, WidgetTokens.level]) {
      final colours = WidgetLevel.values.map(t.colorFor).toSet();
      expect(colours.length, WidgetLevel.values.length);
    }
  });

  test('spans: small 1x1, medium 2x1, large 2x2', () {
    expect(JitteryWidgetTile.spanFor(WidgetTileSize.small), (1, 1));
    expect(JitteryWidgetTile.spanFor(WidgetTileSize.medium), (2, 1));
    expect(JitteryWidgetTile.spanFor(WidgetTileSize.large), (2, 2));
  });

  testWidgets('a small tile shows its value and hides the detail and action', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_host(JitteryWidgetTile(
      label: 'Your gram',
      value: 'Running',
      detail: '3 peers',
      size: WidgetTileSize.small,
      level: WidgetLevel.ok,
      actionLabel: 'Open',
      onAction: () => taps++,
    )));
    expect(find.text('Running'), findsOneWidget);
    expect(find.text('3 peers'), findsNothing);
    expect(find.text('Open'), findsNothing);
    expect(taps, 0);
  });

  testWidgets('a medium tile shows detail and its one action', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_host(JitteryWidgetTile(
      label: 'Passkey',
      value: 'None here',
      detail: 'Add one to sign in on this device.',
      size: WidgetTileSize.medium,
      level: WidgetLevel.attention,
      actionLabel: 'Add a passkey',
      onAction: () => taps++,
    )));
    expect(find.text('Add one to sign in on this device.'), findsOneWidget);
    await tester.tap(find.text('Add a passkey'));
    expect(taps, 1);
  });

  testWidgets('a large tile lays out at the 2x2 size and keeps long values to one line', (tester) async {
    await tester.binding.setSurfaceSize(const Size(340, 340));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_host(SizedBox(
      width: 320,
      height: 320,
      child: JitteryWidgetTile(
        label: 'Notifications',
        value: 'A very long value that cannot fit on one line of a tile at all',
        detail: 'Detail',
        size: WidgetTileSize.large,
        level: WidgetLevel.info,
      ),
    )));
    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.textContaining('A very long value'));
    expect(text.maxLines, 1);
  });

  testWidgets('the drawer docks right for carbon and left for level', (tester) async {
    Future<double> dockX(DesignSystem d) async {
      await tester.pumpWidget(_host(SizedBox(
        width: 800,
        height: 600,
        child: JitteryWidgetDrawer(design: d, children: const [Text('Recent')]),
      )));
      return tester.getTopLeft(find.byType(ListView)).dx;
    }

    final carbonX = await dockX(DesignSystem.carbon);
    final levelX = await dockX(DesignSystem.level);
    expect(carbonX, greaterThan(400));
    expect(levelX, lessThan(10));
  });

  testWidgets('a person can override the dock per device', (tester) async {
    await tester.pumpWidget(_host(SizedBox(
      width: 800,
      height: 600,
      child: JitteryWidgetDrawer(
        design: DesignSystem.carbon,
        dock: WidgetDock.left,
        children: const [Text('Recent')],
      ),
    )));
    expect(tester.getTopLeft(find.byType(ListView)).dx, lessThan(10));
  });
}
