// The Profile rows both Profiles share (P11): the unread count badge on
// Notifications, hidden at 0 and capped at 99+.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/passenger/account/presentation/widgets/profile_menu.dart';
import 'package:mobile/passenger/home/presentation/widgets/home_header.dart';

Widget _row(int? badge) => MaterialApp(
  home: Scaffold(
    body: ProfileMenuSection(
      title: 'PREFERENCES',
      rows: [
        ProfileMenuRow(
          icon: Icons.notifications_outlined,
          title: 'Notifications',
          badge: badge,
          badgeSemantics: (n) => 'Notifications, $n unread',
          onTap: () {},
        ),
      ],
    ),
  ),
);

void main() {
  testWidgets('no badge at 0 or without a count', (tester) async {
    await tester.pumpWidget(_row(0));
    expect(find.byType(UnreadCountBadge), findsNothing);
    await tester.pumpWidget(_row(null));
    expect(find.byType(UnreadCountBadge), findsNothing);
  });

  testWidgets('the unread count, 99+ past 99', (tester) async {
    await tester.pumpWidget(_row(3));
    expect(find.text('3'), findsOneWidget);
    await tester.pumpWidget(_row(140));
    expect(find.text('99+'), findsOneWidget);
  });

  testWidgets('a screen reader hears the count with the title', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_row(3));
    expect(find.bySemanticsLabel('Notifications, 3 unread'), findsOneWidget);
    await tester.pumpWidget(_row(0));
    expect(find.bySemanticsLabel(RegExp('unread')), findsNothing);
    handle.dispose();
  });

  testWidgets('rows are at least 48 px tall', (tester) async {
    await tester.pumpWidget(_row(1));
    expect(
      tester.getSize(find.byType(InkWell)).height,
      greaterThanOrEqualTo(48),
    );
  });
}
