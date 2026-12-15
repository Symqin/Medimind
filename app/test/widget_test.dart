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

  testWidgets('Hari ini selalu menampilkan tombol Diamkan buzzer', (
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

    expect(find.textContaining('Waktunya minum obat'), findsOneWidget);
    expect(find.text('Diamkan buzzer'), findsOneWidget);

    await tester.tap(find.text('Diamkan buzzer'));
    await tester.pumpAndSettle();

    expect(find.text('Buzzer sudah diam'), findsOneWidget);

    await repo.simulasiStatus('MM-A1B2C3', Sekat.siang, StatusSekat.tepatWaktu);
    await tester.pumpAndSettle();

    expect(find.textContaining('Tombol aktif saat alarm berbunyi'), findsOneWidget);
    final muteTextFinder = find.text('Diamkan buzzer');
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
