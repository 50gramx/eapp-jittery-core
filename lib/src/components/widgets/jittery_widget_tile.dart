import 'package:flutter/material.dart';

import '../../design/design_system.dart';
import '../../design/type_scale.dart';

/// Engine tile sizes (doc 16 section 3.1): small 1x1, medium 2x1, large 2x2,
/// and tall 1x2 (founder answer 20 Dec: a fourth, tall size).
enum WidgetTileSize { small, medium, large, tall }

/// The five status levels a widget reads from its contract (doc 16 section 4).
enum WidgetLevel { ok, info, attention, off, unknown }

/// Where the widget drawer sits. The design language chooses the default.
enum WidgetDock { left, right }

/// Per-design-language tokens for widgets and the drawer. Values here, never
/// hex codes in an eApp.
class WidgetTokens {
  const WidgetTokens({
    required this.radius,
    required this.surface,
    required this.grid,
    required this.dock,
    required this.ok,
    required this.info,
    required this.attention,
    required this.off,
    required this.unknown,
    this.ink = const Color(0xFF2B2722),
    this.inkSubtle = const Color(0xFF6B6358),
  });

  /// Text colour on [surface], and its subdued form (labels, metadata).
  final Color ink;
  final Color inkSubtle;

  final double radius;
  final Color surface;
  final Color grid;
  final WidgetDock dock;
  final Color ok;
  final Color info;
  final Color attention;
  final Color off;
  final Color unknown;

  /// 50gramx kit (Carbon-derived): square corners, right dock (Portfolio, brand apps).
  static const carbon = WidgetTokens(
    radius: 4,
    surface: Color(0xFFFFFFFF),
    grid: Color(0xFFE0E0E0),
    dock: WidgetDock.right,
    ok: Color(0xFF296D53),
    info: Color(0xFF2F5F8A),
    attention: Color(0xFF7A5E10),
    off: Color(0xFF8D8D8D),
    unknown: Color(0xFF938C82),
    ink: Color(0xFF161616),
    inkSubtle: Color(0xFF525252),
  );

  /// Level (warm, rounded): left dock by default (browser).
  static const level = WidgetTokens(
    radius: 18,
    surface: Color(0xFFFFFDF9),
    grid: Color(0xFFECE4D8),
    dock: WidgetDock.left,
    ok: Color(0xFF3C5A3F),
    info: Color(0xFF7B6F5F),
    attention: Color(0xFFC0603A),
    off: Color(0xFFB5A993),
    unknown: Color(0xFF938C82),
  );

  static WidgetTokens forDesign(DesignSystem system) =>
      system == DesignSystem.carbon ? carbon : level;

  /// The same language on a dark ground. One component, the tokens change.
  WidgetTokens withBrightness(Brightness brightness) {
    if (brightness == Brightness.light) return this;
    return WidgetTokens(
      radius: radius,
      surface: const Color(0xFF1E1B17),
      grid: const Color(0xFF3A342C),
      dock: dock,
      ok: ok,
      info: info,
      attention: attention,
      off: off,
      unknown: unknown,
      ink: const Color(0xFFF2EEE6),
      inkSubtle: const Color(0xFFB5A993),
    );
  }

  Color colorFor(WidgetLevel level) {
    switch (level) {
      case WidgetLevel.ok:
        return ok;
      case WidgetLevel.info:
        return info;
      case WidgetLevel.attention:
        return attention;
      case WidgetLevel.off:
        return off;
      case WidgetLevel.unknown:
        return unknown;
    }
  }
}

/// One live tile. Status is a word and an edge colour, never colour alone.
class JitteryWidgetTile extends StatelessWidget {
  const JitteryWidgetTile({
    super.key,
    required this.label,
    required this.value,
    required this.size,
    this.level = WidgetLevel.unknown,
    this.detail,
    this.actionLabel,
    this.onAction,
    this.onTap,
    this.design = DesignSystem.level,
  });

  final String label;
  final String value;
  final String? detail;
  final WidgetTileSize size;
  final WidgetLevel level;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Opens what the tile is about (the owning eApp's page or capability). Null: not tappable.
  final VoidCallback? onTap;
  final DesignSystem design;

  /// Engine cell spans for the size (columns x rows).
  static (int, int) spanFor(WidgetTileSize size) {
    switch (size) {
      case WidgetTileSize.small:
        return (1, 1);
      case WidgetTileSize.medium:
        return (2, 1);
      case WidgetTileSize.large:
        return (2, 2);
      case WidgetTileSize.tall:
        return (1, 2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WidgetTokens.forDesign(design);
    final edge = tokens.colorFor(level);
    final showDetail = detail != null && size != WidgetTileSize.small;
    final body = JitteryTextScale.capped(context, child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(tokens.radius),
          border: Border(top: BorderSide(color: edge, width: 3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.max,
          children: [
            Text(label.toUpperCase(),
                style: JitteryType.caption().copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.4)),
            const SizedBox(height: 6),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: JitteryType.figure()),
            if (showDetail) ...[
              const SizedBox(height: 4),
              Text(detail!,
                  maxLines: size == WidgetTileSize.large || size == WidgetTileSize.tall ? 4 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: JitteryType.label(weight: FontWeight.w400)),
            ],
            const Spacer(),
            if (actionLabel != null && onAction != null && size != WidgetTileSize.small)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(onPressed: onAction, child: Text(actionLabel!)),
              ),
          ],
        ),
      ));
    return Semantics(
      container: true,
      label: '$label: $value',
      child: onTap == null
          ? body
          : Material(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(tokens.radius),
              clipBehavior: Clip.antiAlias,
              child: InkWell(key: const Key('widget-tile-tap'), onTap: onTap, child: body),
            ),
    );
  }
}

/// The drawer frame: docks left or right by the design language, holds its
/// sections. Collapse to a handle is the engine's job (doc 16 section 3.3).
class JitteryWidgetDrawer extends StatelessWidget {
  const JitteryWidgetDrawer({
    super.key,
    required this.children,
    this.design = DesignSystem.level,
    this.dock,
    this.width = 300,
  });

  final List<Widget> children;
  final DesignSystem design;

  /// Overrides the design language's dock (a person's per-device choice).
  final WidgetDock? dock;
  final double width;

  @override
  Widget build(BuildContext context) {
    final tokens = WidgetTokens.forDesign(design);
    final side = dock ?? tokens.dock;
    final panel = Container(
      width: width,
      color: tokens.surface,
      child: ListView(padding: const EdgeInsets.all(16), children: children),
    );
    return Align(
      alignment: side == WidgetDock.left ? Alignment.centerLeft : Alignment.centerRight,
      child: panel,
    );
  }
}
