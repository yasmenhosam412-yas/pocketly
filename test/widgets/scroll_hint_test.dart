import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imrpo/features/home/presentation/widgets/more_apps_row.dart';
import 'package:imrpo/features/home/presentation/widgets/scroll_hint.dart';
import 'package:imrpo/l10n/app_localizations.dart';

void main() {
  group("HorizontalScrollHint Tests", () {
    testWidgets("should display arrow", (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: HorizontalScrollHint(color: Colors.black, size: 18),
          ),
        ),
      );

      expect(
        find.byIcon(Icons.keyboard_double_arrow_right_rounded),
        findsOneWidget,
      );
    });
  });

  testWidgets("test more apps", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: Stack(children: const [MoreAppsHandle()])),
      ),
    );

    expect(find.byType(MoreAppsHandle), findsOneWidget);
  });
}
