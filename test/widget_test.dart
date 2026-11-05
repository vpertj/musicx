import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicx/main.dart';
import 'package:musicx/ui/widgets/app_bottom_nav.dart';

void main() {
  testWidgets('App boots and shows home shell', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(500, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ProviderScope(child: MusicxApp()));
    expect(find.byType(AppBottomNav), findsOneWidget);
  });
}
