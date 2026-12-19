import 'package:eapp_jittery_core/eapp_jittery_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child, {Size size = const Size(400, 900)}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: size),
        child: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );

void main() {
  test('tall is a fourth size, 1x2', () {
    expect(WidgetTileSize.values.length, 4);
    expect(JitteryWidgetTile.spanFor(WidgetTileSize.tall), (1, 2));
  });

  testWidgets('a tall tile renders its value and detail', (tester) async {
    await tester.pumpWidget(_host(const SizedBox(
      width: 160,
      height: 320,
      child: JitteryWidgetTile(
        label: 'Meter, this week',
        value: '₹120',
        detail: 'Test mode',
        size: WidgetTileSize.tall,
        level: WidgetLevel.info,
      ),
    )));
    expect(find.text('₹120'), findsOneWidget);
    expect(find.text('Test mode'), findsOneWidget);
  });

  test('a guessed speaker is marked unconfirmed; a confirmed name is plain', () {
    const guessed = EvoTranscriptLine(
        speaker: EvoSpeakerKind.person, text: 'hi', guessedName: 'Amit');
    const confirmed = EvoTranscriptLine(
        speaker: EvoSpeakerKind.person, text: 'hi', confirmedName: 'Amit', guessedName: 'Ravi');
    const unnamed = EvoTranscriptLine(
        speaker: EvoSpeakerKind.person, text: 'hi', speakerIndex: 2);
    expect(guessed.speakerLabel, 'Amit?');
    expect(confirmed.speakerLabel, 'Amit');
    expect(unnamed.speakerLabel, 'Speaker 2, not named');
  });

  testWidgets('partial text is italic and not final; final text is solid', (tester) async {
    await tester.pumpWidget(_host(const JitteryEvoLivePanel(
      voiceState: EvoVoiceState.listening,
      transcript: [
        EvoTranscriptLine(speaker: EvoSpeakerKind.you, text: 'kal ka', isFinal: false),
        EvoTranscriptLine(speaker: EvoSpeakerKind.evo, text: 'Done.'),
      ],
    )));
    final partial = tester.widget<Text>(find.textContaining('kal ka'));
    expect(partial.style?.fontStyle, FontStyle.italic);
    final finalText = tester.widget<Text>(find.text('Done.'));
    expect(finalText.style?.fontStyle, FontStyle.normal);
    expect(find.text('Listening'), findsOneWidget);
  });

  testWidgets('phone talk is disabled with its reason shown', (tester) async {
    await tester.pumpWidget(_host(const JitteryEvoLivePanel(
      voiceState: EvoVoiceState.idle,
      transcript: [],
      talkEnabled: false,
      talkDisabledReason: 'Phones have no engine yet, so no call here.',
    )));
    expect(find.text('Call not on yet'), findsOneWidget);
    expect(find.text('Phones have no engine yet, so no call here.'), findsOneWidget);
  });

  testWidgets('an approval shows its cost and reach; Approve calls back only on tap', (tester) async {
    var approved = 0;
    await tester.pumpWidget(_host(JitteryEvoLivePanel(
      voiceState: EvoVoiceState.thinking,
      transcript: const [],
      approvals: [
        EvoApprovalCard(
          title: 'Post to the board',
          willHappen: 'Adds one card',
          cost: '₹0 test credit',
          reaches: 'Portfolio board',
          onApprove: () => approved++,
          onDecline: () {},
        ),
      ],
    )));
    expect(find.text('Cost: ₹0 test credit'), findsOneWidget);
    expect(approved, 0);
    await tester.tap(find.text('Approve'));
    expect(approved, 1);
  });

  testWidgets('a step shows its serving gram and the metered amount with the test label', (tester) async {
    await tester.pumpWidget(_host(const JitteryEvoLivePanel(
      voiceState: EvoVoiceState.speaking,
      transcript: [],
      steps: [
        EvoLiveStep(
          name: 'Answer',
          state: EvoStepState.done,
          server: 'Your gram, Stone-2',
          meteredAmount: '₹0.40',
          testMode: true,
        ),
      ],
    )));
    expect(find.text('Your gram, Stone-2'), findsOneWidget);
    expect(find.text('₹0.40 (test credit)'), findsOneWidget);
  });

  test('dark keeps the language and swaps the ground', () {
    final light = WidgetTokens.carbon;
    final dark = light.withBrightness(Brightness.dark);
    expect(dark.radius, light.radius);
    expect(dark.dock, light.dock);
    expect(dark.surface, isNot(light.surface));
    expect(light.withBrightness(Brightness.light), same(light));
  });

  testWidgets('the panel renders in phone, tablet and desktop widths', (tester) async {
    for (final w in [360.0, 768.0, 1280.0]) {
      await tester.pumpWidget(_host(
        const JitteryEvoLivePanel(voiceState: EvoVoiceState.idle, transcript: []),
        size: Size(w, 800),
      ));
      expect(tester.takeException(), isNull, reason: 'width $w');
    }
  });
}
