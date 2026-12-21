import 'package:flutter/material.dart';

import '../../design/design_system.dart';
import '../../design/type_scale.dart';
import 'jittery_widget_tile.dart';

/// What kind of thing needs the person (doc 16 section 3.2, "Needs you").
/// Plain kit type: the host knows nothing about flow-bob. The app maps its own
/// model (approvals, background turns, failed feed rows) onto these three.
enum WidgetNeedKind { approval, running, failed }

/// One "Needs you" row. [onAction] is optional (for example "Retry" or "Open").
class WidgetNeedItem {
  const WidgetNeedItem({
    required this.kind,
    required this.key,
    required this.app,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final WidgetNeedKind kind;

  /// Stable within the host, so rows keep their state across rebuilds.
  final String key;

  /// The app that raised it, shown as a small line of metadata.
  final String app;

  /// Person-facing text.
  final String text;

  final String? actionLabel;
  final VoidCallback? onAction;

  /// The word a reader sees for the kind. Colour is never the only cue.
  String get kindLabel {
    switch (kind) {
      case WidgetNeedKind.approval:
        return 'Approval';
      case WidgetNeedKind.running:
        return 'Running';
      case WidgetNeedKind.failed:
        return 'Failed';
    }
  }
}

/// Where this device's gram answers from (doc 16 section 3.2, "Your gram"). The app
/// reads it from its transport and passes it in; the kit only names it.
enum WidgetGramRoute { thisMachine, inAppGram, edge, notConnected }

extension WidgetGramRouteLabel on WidgetGramRoute {
  /// The words a reader sees. Never "node", "daemon", "peer" or "edge" in a first line.
  String get label {
    switch (this) {
      case WidgetGramRoute.thisMachine:
        return 'This machine';
      case WidgetGramRoute.inAppGram:
        return 'In this app';
      case WidgetGramRoute.edge:
        return 'Through the network';
      case WidgetGramRoute.notConnected:
        return 'Not connected';
    }
  }
}

/// One "Recent" row: a notice the app recorded, folded when it repeats (doc 16 section 3.2).
class WidgetRecentItem {
  const WidgetRecentItem({
    required this.app,
    required this.text,
    this.count = 1,
    this.timeLabel,
  });

  final String app;
  final String text;

  /// Repeats folded into this row ("x3" when above one).
  final int count;

  /// A short time the caller formats, for example "14:05".
  final String? timeLabel;
}

/// One tile slot the host lays out. The host never builds the tile itself:
/// the caller's [WidgetTileBuilder] does, from the app's declared contract.
class WidgetHostEntry {
  const WidgetHostEntry({
    required this.id,
    required this.size,
    this.app,
    this.sizes = const [],
  });

  /// Stable id (the tile's name-code, for example EAIT27910).
  final String id;

  /// The size the tile starts at (the person can change it when [sizes] has more than one).
  final WidgetTileSize size;

  /// `org/app` that declared the tile, when it comes from an app's manifest.
  final String? app;

  /// The sizes the person may pick, in the order the resize control cycles them.
  /// Empty means the tile has only [size] (no resize control is shown).
  final List<WidgetTileSize> sizes;
}

/// Builds the widget for one entry. Supplied by the host's mounter.
typedef WidgetTileBuilder =
    Widget Function(BuildContext context, WidgetHostEntry entry);

/// Height of one engine row unit. Small and medium are one unit tall, large and tall two.
const double kWidgetRowHeight = 118;
const double kWidgetGap = 8;

/// The drawer host (doc 16 sections 3.2 and 3.3). It docks beside [child] by the
/// design language's dock (or [dock] when the person chose one), shows the
/// "Needs you" section and the tiles, and minimises to a handle with a badge
/// count. It owns no data: the caller passes the entries, the items and a builder.
class JitteryWidgetHost extends StatefulWidget {
  const JitteryWidgetHost({
    super.key,
    required this.child,
    required this.entries,
    required this.tileBuilder,
    this.needsYou = const [],
    this.design = DesignSystem.level,
    this.dock,
    this.initiallyMinimised = false,
    this.onMinimisedChanged,
    this.width = 300,
    this.minimised,
    this.showHandle = true,
    this.gramRoute,
    this.gramPlace,
    this.evoLive,
    this.recent = const [],
    this.openTabs,
  });

  /// The app's own screen, which the drawer sits beside.
  final Widget child;

  /// Tile slots, in order ("Your gram" first by the caller's ordering).
  final List<WidgetHostEntry> entries;

  final WidgetTileBuilder tileBuilder;

  /// Items that need the person. Shown first in the drawer; counted on the handle.
  final List<WidgetNeedItem> needsYou;

  final DesignSystem design;

  /// Overrides the design language's dock (a person's per-device choice).
  final WidgetDock? dock;

  final bool initiallyMinimised;
  final ValueChanged<bool>? onMinimisedChanged;

  final double width;

  /// Optional external control of the minimised state (true = minimised). The app's own
  /// handle (for example the Evo handle) can open and close the drawer through it. When
  /// given, its value is the source of truth from the first build.
  final ValueNotifier<bool>? minimised;

  /// False hides the kit's own minimised handle, for an app that opens the drawer from
  /// its own handle. A minimised drawer then shows nothing over the child.
  final bool showHandle;

  /// Where this device's gram answers from, and its place (pincode label). Null: not measured yet.
  final WidgetGramRoute? gramRoute;
  final String? gramPlace;

  /// The Evo Live panel. Shown at the top of the drawer while it is open (doc 16 section 10.3).
  final Widget? evoLive;

  /// Last notices across the apps, newest first (doc 16 section 3.2: last 20).
  final List<WidgetRecentItem> recent;

  /// The browser's open tabs. Null for an eApp (the section is browser only).
  final Widget? openTabs;

  /// Phones and small tablets get a bottom sheet at 50% and 90% (doc 16 section 3.2).
  static const double sheetBreakpoint = 700;

  /// The badge count the handle shows: every item that needs a person.
  static int badgeCountFor(List<WidgetNeedItem> items) => items.length;

  @override
  State<JitteryWidgetHost> createState() => _JitteryWidgetHostState();
}

class _JitteryWidgetHostState extends State<JitteryWidgetHost> {
  late bool _minimised = widget.minimised?.value ?? widget.initiallyMinimised;

  /// The size the person picked for a tile this session, by tile id.
  final Map<String, WidgetTileSize> _chosen = {};

  /// Cycles a tile to the next size it allows (doc 16 section 7, answer 4: fixed sizes).
  void _resize(WidgetHostEntry entry) {
    final sizes = entry.sizes;
    if (sizes.length < 2) return;
    final at = sizes.indexOf(_chosen[entry.id] ?? entry.size);
    setState(() => _chosen[entry.id] = sizes[(at + 1) % sizes.length]);
  }

  /// The tile at its current size, with the resize control on top when it has sizes to pick.
  Widget _entryFrame(BuildContext context, WidgetHostEntry entry) {
    final tile = widget.tileBuilder(context, entry);
    if (entry.sizes.length < 2) return tile;
    return Stack(
      children: [
        Positioned.fill(child: tile),
        Positioned(
          top: 0,
          right: 0,
          child: Tooltip(
            message: 'Resize tile',
            child: IconButton(
              key: Key('resize-${entry.id}'),
              visualDensity: VisualDensity.compact,
              iconSize: 16,
              icon: const Icon(Icons.open_in_full),
              onPressed: () => _resize(entry),
            ),
          ),
        ),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    widget.minimised?.addListener(_onExternal);
  }

  @override
  void didUpdateWidget(covariant JitteryWidgetHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.minimised != widget.minimised) {
      oldWidget.minimised?.removeListener(_onExternal);
      widget.minimised?.addListener(_onExternal);
      _minimised = widget.minimised?.value ?? _minimised;
    }
  }

  @override
  void dispose() {
    widget.minimised?.removeListener(_onExternal);
    super.dispose();
  }

  void _onExternal() {
    final value = widget.minimised?.value;
    if (value == null || value == _minimised) return;
    setState(() => _minimised = value);
    widget.onMinimisedChanged?.call(value);
  }

  void _setMinimised(bool value) {
    setState(() => _minimised = value);
    if (widget.minimised != null && widget.minimised!.value != value) {
      widget.minimised!.value = value;
    }
    widget.onMinimisedChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WidgetTokens.forDesign(
      widget.design,
    ).withBrightness(Theme.of(context).brightness);
    final side = widget.dock ?? tokens.dock;
    final alignment = side == WidgetDock.left
        ? Alignment.centerLeft
        : Alignment.centerRight;
    final badge = JitteryWidgetHost.badgeCountFor(widget.needsYou);

    final Widget overlay = _minimised
        ? (!widget.showHandle
              ? const SizedBox.shrink()
              : Align(
                  key: const Key('widget-host-dock'),
                  alignment: alignment,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: _WidgetHandle(
                      badge: badge,
                      tokens: tokens,
                      onTap: () => _setMinimised(false),
                    ),
                  ),
                ))
        : (MediaQuery.of(context).size.width < JitteryWidgetHost.sheetBreakpoint
              ? _bottomSheet(context, tokens)
              : Align(
                  key: const Key('widget-host-dock'),
                  alignment: alignment,
                  child: SizedBox(
                    width: widget.width,
                    child: Material(
                      color: tokens.surface,
                      child: SafeArea(child: _panel(context, tokens)),
                    ),
                  ),
                ));

    return Stack(children: [widget.child, overlay]);
  }

  /// The phone sheet: 50% of the screen, dragged to 90% (doc 16 section 3.2).
  Widget _bottomSheet(BuildContext context, WidgetTokens tokens) {
    return Align(
      key: const Key('widget-host-dock'),
      alignment: Alignment.bottomCenter,
      child: DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        snap: true,
        snapSizes: const [0.5, 0.9],
        builder: (context, controller) => Material(
          color: tokens.surface,
          elevation: 8,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(tokens.radius),
          ),
          child: SafeArea(
            child: _panel(context, tokens, controller: controller),
          ),
        ),
      ),
    );
  }

  /// Sections in doc 16 order: Evo Live (when open), Your gram, Needs you, This app,
  /// Recent, Open tabs (browser only).
  Widget _panel(
    BuildContext context,
    WidgetTokens tokens, {
    ScrollController? controller,
  }) {
    return ListView(
      controller: controller,
      padding: const EdgeInsets.all(16),
      children: [
        if (widget.evoLive != null) ...[
          widget.evoLive!,
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                'Gram drawer',
                style: TextStyle(
                  fontSize: JitteryTypeSize.label,
                  fontWeight: FontWeight.w600,
                  color: tokens.inkSubtle,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Minimise',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => _setMinimised(true),
            ),
          ],
        ),
        _sectionTitle('Your gram', tokens),
        _GramRouteRow(
          route: widget.gramRoute,
          place: widget.gramPlace,
          tokens: tokens,
        ),
        if (widget.needsYou.isNotEmpty) ...[
          _sectionTitle('Needs you', tokens),
          for (final item in widget.needsYou)
            _NeedRow(item: item, tokens: tokens),
        ],
        if (widget.entries.isNotEmpty) ...[
          _sectionTitle('This app', tokens),
          _TileGrid(
            entries: [
              for (final e in widget.entries)
                WidgetHostEntry(
                  id: e.id,
                  size: _chosen[e.id] ?? e.size,
                  app: e.app,
                  sizes: e.sizes,
                ),
            ],
            builder: _entryFrame,
            spacing: kWidgetGap,
          ),
        ],
        _sectionTitle('Recent', tokens),
        if (widget.recent.isEmpty)
          Text(
            'Nothing recent.',
            style: TextStyle(fontSize: JitteryTypeSize.body, color: tokens.inkSubtle),
          )
        else
          for (final r in widget.recent) _RecentRow(item: r, tokens: tokens),
        if (widget.openTabs != null) ...[
          _sectionTitle('Open tabs', tokens),
          widget.openTabs!,
        ],
      ],
    );
  }

  Widget _sectionTitle(String text, WidgetTokens tokens) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 6),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: JitteryTypeSize.caption,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: tokens.inkSubtle,
      ),
    ),
  );
}

/// The minimised handle: 56 px, with a badge when something needs the person.
class _WidgetHandle extends StatelessWidget {
  const _WidgetHandle({
    required this.badge,
    required this.tokens,
    required this.onTap,
  });

  final int badge;
  final WidgetTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: badge == 0
          ? 'Open the gram drawer'
          : 'Open the gram drawer, $badge need you',
      child: Stack(
        key: const Key('widget-host-handle'),
        clipBehavior: Clip.none,
        children: [
          Material(
            color: tokens.surface,
            shape: const CircleBorder(),
            elevation: 2,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: 56,
                height: 56,
                child: Icon(Icons.hub_outlined, color: tokens.ok),
              ),
            ),
          ),
          if (badge > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                key: const Key('widget-host-badge'),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: tokens.attention,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$badge',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: JitteryTypeSize.caption,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NeedRow extends StatelessWidget {
  const _NeedRow({required this.item, required this.tokens});

  final WidgetNeedItem item;
  final WidgetTokens tokens;

  @override
  Widget build(BuildContext context) {
    // A running turn asks nothing of the person (info); approvals and failures do (attention).
    final edge = item.kind == WidgetNeedKind.running
        ? tokens.info
        : tokens.attention;
    return Container(
      key: Key('needs-you-${item.key}'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.radius),
        border: Border(left: BorderSide(color: edge, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${item.kindLabel} · ${item.app}',
            style: TextStyle(
              fontSize: JitteryTypeSize.caption,
              color: tokens.inkSubtle,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(item.text, style: TextStyle(fontSize: JitteryTypeSize.body, color: tokens.ink)),
          if (item.actionLabel != null && item.onAction != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: item.onAction,
                child: Text(item.actionLabel!),
              ),
            ),
        ],
      ),
    );
  }
}

/// Lays small and tall tiles two to a row, medium and large full width.
class _TileGrid extends StatelessWidget {
  const _TileGrid({
    required this.entries,
    required this.builder,
    required this.spacing,
  });

  final List<WidgetHostEntry> entries;
  final WidgetTileBuilder builder;
  final double spacing;

  static double _heightFor(WidgetTileSize size) =>
      (JitteryWidgetTile.spanFor(size).$2) * kWidgetRowHeight +
      (JitteryWidgetTile.spanFor(size).$2 - 1) * kWidgetGap;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    var pending = <WidgetHostEntry>[];

    void flushHalves() {
      if (pending.isEmpty) return;
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < pending.length; i++) ...[
              if (i > 0) SizedBox(width: spacing),
              Expanded(
                child: SizedBox(
                  height: _heightFor(pending[i].size),
                  child: builder(context, pending[i]),
                ),
              ),
            ],
            if (pending.length == 1) Expanded(child: const SizedBox()),
          ],
        ),
      );
      rows.add(SizedBox(height: spacing));
      pending = <WidgetHostEntry>[];
    }

    for (final entry in entries) {
      if (entry.size == WidgetTileSize.small ||
          entry.size == WidgetTileSize.tall) {
        pending.add(entry);
        if (pending.length == 2) flushHalves();
        continue;
      }
      flushHalves();
      rows.add(
        SizedBox(
          height: _heightFor(entry.size),
          width: double.infinity,
          child: builder(context, entry),
        ),
      );
      rows.add(SizedBox(height: spacing));
    }
    flushHalves();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );
  }
}

/// "Your gram": the route this device answers through, from the app's transport state.
class _GramRouteRow extends StatelessWidget {
  const _GramRouteRow({
    required this.route,
    required this.place,
    required this.tokens,
  });

  final WidgetGramRoute? route;
  final String? place;
  final WidgetTokens tokens;

  @override
  Widget build(BuildContext context) {
    final r = route;
    final Color dot = r == null
        ? tokens.unknown
        : r == WidgetGramRoute.notConnected
        ? tokens.attention
        : tokens.ok;
    final text = r == null ? 'Not measured yet' : r.label;
    return Container(
      key: const Key('widget-host-gram-route'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.radius),
        border: Border.all(color: tokens.grid),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: JitteryTypeSize.body,
                color: tokens.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (place != null && place!.isNotEmpty)
            Text(
              place!,
              style: TextStyle(
                fontSize: JitteryTypeSize.label,
                color: tokens.inkSubtle,
                fontFamily: 'monospace',
              ),
            ),
        ],
      ),
    );
  }
}

/// One "Recent" row. Repeats show their count; the time is the caller's label.
class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.item, required this.tokens});

  final WidgetRecentItem item;
  final WidgetTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.grid)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              item.app,
              if (item.timeLabel != null) item.timeLabel!,
              if (item.count > 1) 'x${item.count}',
            ].join(' · '),
            style: TextStyle(
              fontSize: JitteryTypeSize.caption,
              color: tokens.inkSubtle,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(item.text, style: TextStyle(fontSize: JitteryTypeSize.body, color: tokens.ink)),
        ],
      ),
    );
  }
}
