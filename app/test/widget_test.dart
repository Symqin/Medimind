import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medimind/main.dart';
import 'package:medimind/models/models.dart';
import 'package:medimind/services/medimind_repository.dart';
import 'package:medimind/services/notification_service.dart';
import 'package:medimind/services/theme_controller.dart';

void main() {
  testWidgets('MediMindApp menampilkan layar Login dan tombol ubah tema bekerja', (
    WidgetTester tester,
  ) async {
    final repo = DemoMediMindRepository();
    final notifications = NotificationService();
    final themeController = ThemeController(initialMode: ThemeMode.light);

    await tester.pumpWidget(
      MediMindApp(
        repository: repo,
        notificationService: notifications,
        themeController: themeController,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('MediMind'), findsOneWidget);
    expect(find.text('Masuk dengan Google'), findsOneWidget);
    expect(find.text('Masuk dengan Akun Demo'), findsOneWidget);

    final toggleFinder = find.byTooltip('Ubah tema terang/gelap');
    expect(toggleFinder, findsOneWidget);
    expect(themeController.mode, ThemeMode.light);

    await tester.tap(toggleFinder);
    await tester.pumpAndSettle();
    expect(themeController.mode, ThemeMode.dark);
  });

  testWidgets('Dashboard selalu menampilkan tombol Diamkan Buzzer', (
    WidgetTester tester,
  ) async {
    final repo = DemoMediMindRepository(startLoggedIn: true);
    final notifications = NotificationService();
    final themeController = ThemeController(initialMode: ThemeMode.light);

    await tester.pumpWidget(
      MediMindApp(
        repository: repo,
        notificationService: notifications,
        themeController: themeController,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Alarm Buzzer Berbunyi'), findsOneWidget);
    expect(find.text('Diamkan Buzzer'), findsOneWidget);

    await tester.tap(find.text('Diamkan Buzzer'));
    await tester.pumpAndSettle();

    expect(find.text('Alarm Aktif (Buzzer Diam)'), findsOneWidget);
    expect(find.text('Buzzer Sudah Diam'), findsOneWidget);

    await repo.simulasiStatus('MM-A1B2C3', Sekat.siang, StatusSekat.tepatWaktu);
    await tester.pumpAndSettle();

    expect(find.text('Kontrol Buzzer'), findsOneWidget);
    final muteTextFinder = find.text('Diamkan Buzzer');
    expect(muteTextFinder, findsOneWidget);

    final button = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: muteTextFinder,
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      ),
    );
    expect(button.onPressed, isNull);
  });
}
