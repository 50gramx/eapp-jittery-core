import 'package:flutter/material.dart';

import '../../design/design_system.dart';
import '../../design/type_scale.dart';
import 'jittery_widget_tile.dart';

/// Voice state shown in the Evo Live header (doc 16 section 10.3).
enum EvoVoiceState { listening, thinking, speaking, idle }

/// Who said a transcript line. A guessed name is never shown as confirmed.
enum EvoSpeakerKind { you, evo, person }

/// One transcript line. A turn is partial (still being heard) or final.
/// Founder answer 20 Dec: a guessed name is shown marked, e.g. "Amit?".
class EvoTranscriptLine {
  const EvoTranscriptLine({
    required this.speaker,
    required this.text,
    this.isFinal = true,
    this.language,
    this.confirmedName,
    this.guessedName,
    this.speakerIndex,
  });

  final EvoSpeakerKind speaker;
  final String text;

  /// False while the words are still being heard (italic, caret).
  final bool isFinal;

  /// Language of this turn, for example `hi-IN` or `hi to en`.
  final String? language;

  /// A name the person confirmed. Shown plainly.
  final String? confirmedName;

  /// A name the system guessed and the person has not confirmed. Shown with `?`.
  final String? guessedName;

  /// Ordinal used when no name is known: "speaker 2, not named".
  final int? speakerIndex;

  /// The label a reader sees for the speaker, never implying a guess is fact.
  String get speakerLabel {
    switch (speaker) {
      case EvoSpeakerKind.you:
        return 'You';
      case EvoSpeakerKind.evo:
        return 'Evo';
      case EvoSpeakerKind.person:
        if (confirmedName != null && confirmedName!.isNotEmpty) return confirmedName!;
        if (guessedName != null && guessedName!.isNotEmpty) return '${guessedName!}?';
        return speakerIndex == null ? 'Speaker, not named' : 'Speaker $speakerIndex, not named';
    }
  }
}

/// One live step (doc 16 section 10.5 item 2). Its amount comes from the call's
/// metering record, so the panel shows the same figure the ledger keeps.
class EvoLiveStep {
  const EvoLiveStep({
    required this.name,
    required this.state,
    required this.server,
    this.measured,
    this.meteredAmount,
    this.testMode = false,
  });

  final String name;
  final EvoStepState state;

  /// The gram that served the step, for example "Your gram, Stone-2".
  final String server;
  final String? measured;

  /// Metered amount as the ledger keeps it. Null when not yet metered.
  final String? meteredAmount;

  /// While test mode is on, the amount is a test credit and says so.
  final bool testMode;
}

enum EvoStepState { done, running, held }

/// A Needs-you approval inside the transcript. The engine holds the step until
/// the person acts; a tile or the panel never approves on its own.
class EvoApprovalCard {
  const EvoApprovalCard({
    required this.title,
    required this.willHappen,
    required this.cost,
    required this.reaches,
    required this.onApprove,
    required this.onDecline,
    this.onShowPost,
  });

  final String title;
  final String willHappen;
  final String cost;
  final String reaches;
  final VoidCallback onApprove;
  final VoidCallback onDecline;
  final VoidCallback? onShowPost;
}

/// Evo Live docked panel (doc 16 section 10.3). One component for both design
/// languages and both brightnesses; tokens only.
class JitteryEvoLivePanel extends StatelessWidget {
  const JitteryEvoLivePanel({
    super.key,
    required this.voiceState,
    required this.transcript,
    this.steps = const [],
    this.approvals = const [],
    this.handoffLabel,
    this.onHandoffOpen,
    this.onMinimise,
    this.design = DesignSystem.level,
    this.brightness = Brightness.light,
    this.language,
    this.talkEnabled = true,
    this.talkDisabledReason,
    this.onTalkStart,
    this.onTalkEnd,
    this.onSendText,
  });

  final EvoVoiceState voiceState;
  final List<EvoTranscriptLine> transcript;
  final List<EvoLiveStep> steps;
  final List<EvoApprovalCard> approvals;
  final String? handoffLabel;
  final VoidCallback? onHandoffOpen;
  final VoidCallback? onMinimise;
  final DesignSystem design;
  final Brightness brightness;
  final String? language;

  /// False on phones until a phone engine exists (doc 16 section 10.5 item 5).
  final bool talkEnabled;
  final String? talkDisabledReason;
  final VoidCallback? onTalkStart;
  final VoidCallback? onTalkEnd;
  final ValueChanged<String>? onSendText;

  static String voiceStateWord(EvoVoiceState s) {
    switch (s) {
      case EvoVoiceState.listening:
        return 'Listening';
      case EvoVoiceState.thinking:
        return 'Thinking';
      case EvoVoiceState.speaking:
        return 'Speaking';
      case EvoVoiceState.idle:
        return 'Ready';
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = WidgetTokens.forDesign(design).withBrightness(brightness);
    final textStyle = TextStyle(color: t.ink, fontSize: JitteryTypeSize.body);
    final subtle = TextStyle(color: t.inkSubtle, fontSize: JitteryTypeSize.label);
    return Semantics(
      container: true,
      label: 'Evo Live, ${voiceStateWord(voiceState)}',
      child: Container(
        color: t.surface,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // 1. Header: voice state word and dot, minimise.
            Row(children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: t.colorFor(WidgetLevel.info), shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(voiceStateWord(voiceState), style: textStyle.copyWith(fontWeight: FontWeight.w600)),
              const Spacer(),
              if (language != null) Text(language!, style: subtle),
              if (onMinimise != null)
                IconButton(
                  tooltip: 'Minimise Evo Live',
                  onPressed: onMinimise,
                  icon: Icon(Icons.close, color: t.ink, size: 18),
                ),
            ]),
            const Divider(),
            // 2. Transcript: one row per turn, partial italic, final solid.
            if (transcript.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text('Nothing said yet. Hold to talk or type to Evo.', style: subtle),
              )
            else
              ...transcript.map((line) => _TranscriptRow(line: line, tokens: t)),
            // 3. Live steps.
            if (steps.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('What Evo is doing', style: subtle.copyWith(fontWeight: FontWeight.w600)),
              ...steps.map((s) => _StepRow(step: s, tokens: t)),
            ],
            // 4. Handoff is a row, not a takeover.
            if (handoffLabel != null) ...[
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: Text(handoffLabel!, style: textStyle)),
                if (onHandoffOpen != null)
                  TextButton(onPressed: onHandoffOpen, child: const Text('Open')),
              ]),
            ],
            // 5. Needs you: approvals hold their step until the person acts.
            for (final a in approvals) _ApprovalTile(card: a, tokens: t),
            // 6. Compose: text field and push-to-talk, one talk control.
            const SizedBox(height: 12),
            if (onSendText != null)
              TextField(
                decoration: const InputDecoration(hintText: 'Type to Evo', isDense: true),
                onSubmitted: onSendText,
              ),
            const SizedBox(height: 8),
            Semantics(
              button: true,
              enabled: talkEnabled,
              label: talkEnabled ? 'Hold to talk' : 'Call not on yet',
              child: GestureDetector(
                onLongPressStart: talkEnabled && onTalkStart != null ? (_) => onTalkStart!() : null,
                onLongPressEnd: talkEnabled && onTalkEnd != null ? (_) => onTalkEnd!() : null,
                child: Container(
                  alignment: Alignment.center,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(t.radius),
                    border: Border.all(color: talkEnabled ? t.ink : t.grid),
                  ),
                  child: Text(
                    talkEnabled ? 'Hold to talk' : 'Call not on yet',
                    style: TextStyle(color: talkEnabled ? t.ink : t.inkSubtle, fontSize: JitteryTypeSize.body),
                  ),
                ),
              ),
            ),
            if (!talkEnabled && talkDisabledReason != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(talkDisabledReason!, style: subtle),
              ),
          ],
        ),
      ),
    );
  }
}

class _TranscriptRow extends StatelessWidget {
  const _TranscriptRow({required this.line, required this.tokens});

  final EvoTranscriptLine line;
  final WidgetTokens tokens;

  @override
  Widget build(BuildContext context) {
    final partial = !line.isFinal;
    final body = line.text + (partial ? ' ▍' : '');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(line.speakerLabel,
                style: TextStyle(color: tokens.inkSubtle, fontSize: JitteryTypeSize.caption, fontWeight: FontWeight.w600)),
            if (line.language != null) ...[
              const SizedBox(width: 6),
              Text(line.language!, style: TextStyle(color: tokens.inkSubtle, fontSize: JitteryTypeSize.caption)),
            ],
          ]),
          Text(
            body,
            style: TextStyle(
              color: partial ? tokens.inkSubtle : tokens.ink,
              fontSize: JitteryTypeSize.body,
              fontStyle: partial ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, required this.tokens});

  final EvoLiveStep step;
  final WidgetTokens tokens;

  @override
  Widget build(BuildContext context) {
    final icon = switch (step.state) {
      EvoStepState.done => Icons.check_circle_outline,
      EvoStepState.running => Icons.more_horiz,
      EvoStepState.held => Icons.pause_circle_outline,
    };
    final amount = step.meteredAmount == null
        ? null
        : '${step.meteredAmount!}${step.testMode ? ' (test credit)' : ''}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 16, color: tokens.ink),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(step.name, style: TextStyle(color: tokens.ink, fontSize: JitteryTypeSize.body)),
            Text(step.server, style: TextStyle(color: tokens.inkSubtle, fontSize: JitteryTypeSize.caption, fontFamily: 'monospace')),
            if (step.measured != null)
              Text(step.measured!, style: TextStyle(color: tokens.inkSubtle, fontSize: JitteryTypeSize.caption)),
          ]),
        ),
        if (amount != null) Text(amount, style: JitteryType.cell(color: tokens.ink, numeric: true)),
      ]),
    );
  }
}

class _ApprovalTile extends StatelessWidget {
  const _ApprovalTile({required this.card, required this.tokens});

  final EvoApprovalCard card;
  final WidgetTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tokens.radius),
        border: Border(left: BorderSide(color: tokens.colorFor(WidgetLevel.attention), width: 3)),
        color: tokens.surface,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Needs you: ${card.title}',
            style: TextStyle(color: tokens.ink, fontWeight: FontWeight.w600, fontSize: JitteryTypeSize.body)),
        const SizedBox(height: 4),
        Text(card.willHappen, style: TextStyle(color: tokens.ink, fontSize: JitteryTypeSize.label)),
        Text('Cost: ${card.cost}', style: TextStyle(color: tokens.inkSubtle, fontSize: JitteryTypeSize.label)),
        Text('Reaches: ${card.reaches}', style: TextStyle(color: tokens.inkSubtle, fontSize: JitteryTypeSize.label)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, children: [
          FilledButton(onPressed: card.onApprove, child: const Text('Approve')),
          OutlinedButton(onPressed: card.onDecline, child: const Text('Decline')),
          if (card.onShowPost != null)
            TextButton(onPressed: card.onShowPost, child: const Text('Show what it will post')),
        ]),
      ]),
    );
  }
}
