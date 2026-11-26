import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumio/main.dart';
import 'package:lumio/models/ai_model.dart';
import 'package:lumio/models/aspect.dart';
import 'package:lumio/state/lumio_controller.dart';

void main() {
  group('LumioController helpers', () {
    test('normalizes server URLs', () {
      expect(
        LumioController.normalizeServerUrl(' 10.0.0.5:8000/ '),
        'http://10.0.0.5:8000',
      );
      expect(
        LumioController.normalizeServerUrl('https://host:1//'),
        'https://host:1',
      );
    });

    test('validates server URLs', () {
      expect(LumioController.validateServerUrl(''), isNotNull);
      expect(LumioController.validateServerUrl('192.168.1.2:8000'), isNull);
    });

    test('maps legacy aspect values onto API values', () {
      expect(AspectOption.fromApi('9:16'), AspectOption.portrait);
      expect(AspectOption.fromApi('3:2'), AspectOption.landscape);
      expect(AspectOption.fromApi('square'), AspectOption.square);
      expect(AspectOption.fromApi(null), AspectOption.square);
    });

    test('model selection resets steps to the model default', () {
      final c = LumioController();
      c.selectModel(AiModel.fibo2);
      expect(c.steps, 25);
      c.selectModel(AiModel.moss);
      expect(c.steps, 8);
      c.setSteps(25);
      expect(c.steps, 25);
      c.setSteps(13); // unsupported, ignored
      expect(c.steps, 25);
      c.dispose();
    });
  });

  group('UI smoke tests', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<void> pumpApp(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const LumioApp());
      await tester.pumpAndSettle();
    }

    testWidgets('create → generate flow renders and validates prompt', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(find.text('Select a model'), findsOneWidget);
      expect(find.text('MOSS Image'), findsOneWidget);

      await tester.tap(find.text('Fibo2 Image'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Create Image'));
      await tester.pumpAndSettle();
      expect(find.text('Generate'), findsOneWidget);
      // Fibo2 only supports 25 steps.
      expect(find.text('25 (Quality)'), findsOneWidget);
      expect(find.text('8 (Optimized)'), findsNothing);

      expect(find.text('Advanced Settings'), findsNothing);

      await tester.tap(find.text('Generate Image'));
      await tester.pumpAndSettle();
      expect(
        find.text('Add a little more detail to your prompt.'),
        findsOneWidget,
      );

      // Typing clears the error.
      await tester.enterText(find.byType(TextField).first, 'A misty forest');
      await tester.pumpAndSettle();
      expect(
        find.text('Add a little more detail to your prompt.'),
        findsNothing,
      );
    });

    testWidgets('library and settings tabs render', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();
      expect(find.text('Your images will live here'), findsOneWidget);

      await tester.tap(find.text('Settings').last);
      await tester.pumpAndSettle();
      expect(find.text('Lumio API address'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '');
      await tester.tap(find.text('Save & test connection'));
      await tester.pumpAndSettle();
      expect(find.text('Enter the address of your Lumio API.'), findsOneWidget);
    });

    testWidgets('screens fit at large text sizes', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 780),
            textScaler: TextScaler.linear(1.6),
          ),
          child: const LumioApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
