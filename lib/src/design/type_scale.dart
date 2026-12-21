import 'package:flutter/material.dart';

/// The kit's type tokens: one size per role, read through the device text scale.
///
/// Flutter's [Text] already multiplies [TextStyle.fontSize] by
/// [MediaQueryData.textScaler], so a token keeps the OS setting. What this file
/// adds: (1) one named size per role, so components stop carrying raw numbers;
/// (2) a cap on the scale for dense surfaces (tiles, table cells, list rows),
/// where an uncapped 300% setting breaks the layout before it helps anyone;
/// (3) a figure style with tabular numerals, so a number that updates or sits
/// in a column does not shift its neighbours.
///
/// Contracts name roles (`body`, `figure`), never sizes.
abstract final class JitteryTypeSize {
  static const double caption = 11;
  static const double label = 12;
  static const double body = 14;
  static const double heading = 18;
  static const double display = 32;

  /// Metric value in a tile. Sits between heading and display.
  static const double figure = 22;
}

/// WCAG 1.4.4 asks that text stays usable at 200%. Dense surfaces use this cap
/// so a larger OS setting grows the text without pushing tiles off screen.
abstract final class JitteryTextScale {
  static const double denseMax = 2.0;

  /// Wrap a dense surface so its text scales at most [denseMax].
  static Widget capped(BuildContext context, {required Widget child, double max = denseMax}) {
    final data = MediaQuery.of(context);
    return MediaQuery(
      data: data.copyWith(textScaler: data.textScaler.clamp(maxScaleFactor: max)),
      child: child,
    );
  }
}

/// Role-based text styles. Colour is applied by the caller.
abstract final class JitteryType {
  static TextStyle caption({Color? color}) =>
      TextStyle(fontSize: JitteryTypeSize.caption, color: color);

  static TextStyle label({Color? color, FontWeight weight = FontWeight.w600}) =>
      TextStyle(fontSize: JitteryTypeSize.label, fontWeight: weight, color: color);

  static TextStyle body({Color? color, FontStyle? style}) =>
      TextStyle(fontSize: JitteryTypeSize.body, color: color, fontStyle: style);

  static TextStyle heading({Color? color}) =>
      TextStyle(fontSize: JitteryTypeSize.heading, fontWeight: FontWeight.w600, color: color);

  static TextStyle display({Color? color}) =>
      TextStyle(fontSize: JitteryTypeSize.display, fontWeight: FontWeight.w600, color: color);

  /// Numbers in tiles, tables and KPIs: tabular numerals so columns align and
  /// live values do not jitter as digits change.
  static TextStyle figure({Color? color, double size = JitteryTypeSize.figure}) => TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w600,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  /// Table cell text. Numeric cells pass [numeric] so they right-align with
  /// tabular figures; text cells keep proportional letters.
  static TextStyle cell({Color? color, bool numeric = false}) => TextStyle(
        fontSize: JitteryTypeSize.body,
        color: color,
        fontFeatures: numeric ? const [FontFeature.tabularFigures()] : null,
      );
}
