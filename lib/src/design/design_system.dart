import 'design_tokens.dart';

/// The design language a contract renders in (SA-UI). `level` is the
/// Material-flavored consumer surface (default); `carbon` is the IBM
/// Carbon-flavored, data-dense, enterprise-legible surface used for the EP&N
/// infra/dashboard eApps.
///
/// The contract-driven engine separates *what* (component code) from *how*
/// (composer + tokens); DesignSystem is the dimension added to the "how", so
/// the same contract renders consumer-friendly or enterprise-grade with no
/// eApp rewrite.
enum DesignSystem {
  level,
  carbon;

  /// Parse a contract `design_system` / `design-language` value. The kit registry owns
  /// the mapping: a kit's `family` decides the surface (50gramx, its aliases and
  /// `carbon` are the carbon family; anything unknown is the level family, the default).
  static DesignSystem fromContract(Object? value) {
    return DesignKitRegistry.resolveMetadata(value).family == 'carbon'
        ? DesignSystem.carbon
        : DesignSystem.level;
  }

  /// The string the ComposerFactory keys on.
  String get id => name;
}
