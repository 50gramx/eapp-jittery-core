import 'package:flutter/material.dart';

import '../../design/design_tokens.dart';
import '../../design/type_scale.dart';

/// EIC1044: the story layout. A long-form document (vision, strategy, roadmap)
/// read top to bottom as one piece: a reading column, a clear hierarchy, pull
/// quotes that break the rhythm, and figures that carry their own caption.
///
/// The kit owns the look (width, line height, rhythm, colour). A contract only
/// names the blocks and their text: `story: { blocks: [...] }`. No sizes.
abstract final class JitteryStoryCode {
  static const String eic = 'EIC1044';
}

/// One block of a story. Build a list of these in order.
sealed class JitteryStoryBlock {
  const JitteryStoryBlock();
}

/// A section heading. [level] 1 is the chapter title, 2 is a section.
final class JitteryStoryHeading extends JitteryStoryBlock {
  const JitteryStoryHeading(this.text, {this.level = 2});
  final String text;
  final int level;
}

final class JitteryStoryParagraph extends JitteryStoryBlock {
  const JitteryStoryParagraph(this.text);
  final String text;
}

/// A quoted line set apart from the body. [attribution] is optional.
final class JitteryStoryPullQuote extends JitteryStoryBlock {
  const JitteryStoryPullQuote(this.text, {this.attribution});
  final String text;
  final String? attribution;
}

/// A figure slot: any widget (chart, image, diagram) with its caption.
final class JitteryStoryFigure extends JitteryStoryBlock {
  const JitteryStoryFigure({required this.child, this.caption});
  final Widget child;
  final String? caption;
}

class JitteryStory extends StatelessWidget {
  const JitteryStory({super.key, required this.blocks, this.maxReadingWidth = 680});

  final List<JitteryStoryBlock> blocks;

  /// Reading measure. 680 dp is about 70 characters at body size: the
  /// comfortable line length for prose.
  final double maxReadingWidth;

  /// Body line height. 1.6 keeps long paragraphs readable at any text scale.
  static const double lineHeight = 1.6;

  @override
  Widget build(BuildContext context) {
    final t = DesignTokens.of(context);
    final body = JitteryType.body(color: t.contentPrimary).copyWith(height: lineHeight);
    final muted = JitteryType.caption(color: t.contentSecondary).copyWith(height: lineHeight);

    final children = <Widget>[];
    for (final block in blocks) {
      if (children.isNotEmpty) children.add(const SizedBox(height: 16));
      switch (block) {
        case JitteryStoryHeading(:final text, :final level):
          final isChapter = level <= 1;
          children.add(Semantics(
            header: true,
            child: Text(
              text,
              style: (isChapter ? JitteryType.display(color: t.contentPrimary) : JitteryType.heading(color: t.contentPrimary)),
            ),
          ));
        case JitteryStoryParagraph(:final text):
          children.add(Text(text, style: body));
        case JitteryStoryPullQuote(:final text, :final attribution):
          children.add(Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: t.accent, width: 3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: JitteryType.heading(color: t.contentPrimary).copyWith(height: lineHeight)),
                if (attribution != null) ...[
                  const SizedBox(height: 6),
                  Text('— $attribution', style: muted),
                ],
              ],
            ),
          ));
        case JitteryStoryFigure(:final child, :final caption):
          children.add(Semantics(
            container: true,
            label: caption,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                child,
                if (caption != null) ...[
                  const SizedBox(height: 6),
                  Text(caption, style: muted),
                ],
              ],
            ),
          ));
      }
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxReadingWidth),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: children,
          ),
        ),
      ),
    );
  }
}
