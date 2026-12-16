
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:clickbox_vpn/main.dart';

void main() {
  testWidgets('ClickBoX VPN home screen renders',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ClickBoxApp());

    expect(find.text('ClickBoX VPN'), findsOneWidget);
    expect(find.text('وضعیت اتصال'), findsOneWidget);
  });
}
