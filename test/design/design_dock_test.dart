import 'package:eapp_jittery_core/eapp_jittery_core.dart';
import 'package:flutter_test/flutter_test.dart';

// The dock follows the design language the contract names (doc 16 section 10, founder
// decision): 50gramx and its aliases dock RIGHT (Portfolio, brand apps); level dock LEFT
// (browser); the person's per-device override still wins (JitteryWidgetDrawer dock:).
void main() {
  test('50gramx docks right: the kit resolves to the carbon family, not the level default', () {
    expect(DesignSystem.fromContract('50gramx'), DesignSystem.carbon);
    expect(DesignSystem.fromContract('fiftygramx'), DesignSystem.carbon);
    expect(DesignSystem.fromContract('epn-carbon'), DesignSystem.carbon);
    expect(WidgetTokens.forDesign(DesignSystem.fromContract('50gramx')).dock, WidgetDock.right);
  });

  test('carbon and level keep their docks; unknown and empty stay on level (left)', () {
    expect(DesignSystem.fromContract('carbon'), DesignSystem.carbon);
    expect(DesignSystem.fromContract('level'), DesignSystem.level);
    expect(DesignSystem.fromContract(null), DesignSystem.level);
    expect(DesignSystem.fromContract('not-a-kit'), DesignSystem.level);
    expect(WidgetTokens.forDesign(DesignSystem.fromContract('level')).dock, WidgetDock.left);
  });
}
