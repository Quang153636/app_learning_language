import 'package:app_learning_language/app/app.dart';
import 'package:app_learning_language/app/theme/app_theme_mode.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (!const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) return;

  testWidgets('Create Post EN destination stays readable in Dark', (
    tester,
  ) async {
    await pumpPreviewRoute(tester, '/__preview/community/create/en');
    final label = find.text('Đăng vào: Cộng đồng Tiếng Anh · EN');
    expectRenderedTextContrast(tester, label);
  });

  testWidgets('Create Group EN language banner stays readable in Dark', (
    tester,
  ) async {
    await pumpPreviewRoute(tester, '/__preview/community/group/create/en');
    expectRenderedTextContrast(tester, find.text('Ngôn ngữ nhóm: Tiếng Anh'));
  });

  testWidgets('Groups EN avatar initials stay readable in Dark', (
    tester,
  ) async {
    await pumpGroups(tester);
    final initials = find.text('IV');
    final avatar = tester.widget<CircleAvatar>(
      find.ancestor(of: initials, matching: find.byType(CircleAvatar)).first,
    );
    expectTextAgainstColor(tester, initials, avatar.backgroundColor!);
  });

  testWidgets('Groups joined status stays readable in Dark', (tester) async {
    await pumpGroups(tester);
    final joined = find.text('Đã vào').first;
    final chip = tester.widget<Chip>(
      find.ancestor(of: joined, matching: find.byType(Chip)).first,
    );
    expectTextAgainstColor(tester, joined, chip.backgroundColor!);
  });

  testWidgets('Post Detail EN language chip stays readable in Dark', (
    tester,
  ) async {
    await pumpPreviewRoute(tester, '/__preview/community/post/en/en-tip');
    final code = find.text('EN');
    final chip = tester.widget<Chip>(
      find.ancestor(of: code, matching: find.byType(Chip)).first,
    );
    expectTextAgainstColor(tester, code, chip.backgroundColor!);
  });

  testWidgets('Join Group EN language badge stays readable in Dark', (
    tester,
  ) async {
    await pumpPreviewRoute(tester, '/__preview/community/group/join/en');
    expectRenderedTextContrast(tester, find.text('EN Tiếng Anh'));
  });

  testWidgets('Chat EN avatar initials stay readable in Dark', (tester) async {
    await pumpPreviewRoute(tester, '/__preview/community/chat/en/lan-anh');
    final initials = find.text('LA');
    final avatar = tester.widget<CircleAvatar>(
      find.ancestor(of: initials, matching: find.byType(CircleAvatar)).first,
    );
    expectTextAgainstColor(tester, initials, avatar.backgroundColor!);
  });

  testWidgets('Chat EN language chip stays readable in Dark', (tester) async {
    await pumpPreviewRoute(tester, '/__preview/community/chat/en/lan-anh');
    final code = find.text('EN');
    final chip = tester.widget<Chip>(
      find.ancestor(of: code, matching: find.byType(Chip)).first,
    );
    expectTextAgainstColor(tester, code, chip.backgroundColor!);
  });

  testWidgets('Chat EN online status stays readable on Dark surface', (
    tester,
  ) async {
    await pumpPreviewRoute(tester, '/__preview/community/chat/en/lan-anh');
    final status = find.text('Đang hoạt động · Cùng học EN');
    final surface = Theme.of(tester.element(status)).colorScheme.surface;
    expectTextAgainstColor(tester, status, surface);
  });

  testWidgets('Join Group found badge stays readable in Dark', (tester) async {
    await pumpPreviewRoute(tester, '/__preview/community/group/join/en');
    await tester.enterText(
      find.byKey(const ValueKey('group-invite-code')),
      'LINGO-EN-4829',
    );
    await tester.tap(find.text('Tìm'));
    await tester.pumpAndSettle();
    expectRenderedTextContrast(tester, find.text('Đã tìm thấy nhóm'));
  });

  testWidgets('Join Group result EN badge stays readable in Dark', (
    tester,
  ) async {
    await pumpPreviewRoute(tester, '/__preview/community/group/join/en');
    await tester.enterText(
      find.byKey(const ValueKey('group-invite-code')),
      'LINGO-EN-4829',
    );
    await tester.tap(find.text('Tìm'));
    await tester.pumpAndSettle();
    expectRenderedTextContrast(tester, find.text('EN'));
  });

  testWidgets('Join Group search action stays readable in Dark', (
    tester,
  ) async {
    await pumpPreviewRoute(tester, '/__preview/community/group/join/en');
    expectFilledButtonTextContrast(tester, find.text('Tìm'));
  });

  for (final language in ['en', 'zh']) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      final zh = language == 'zh';
      final code = language.toUpperCase();

      testWidgets('Create Post $code $mode banner contrast', (tester) async {
        await pumpPreviewRoute(
          tester,
          '/__preview/community/create/$language',
          mode: mode,
        );
        expectRenderedTextContrast(
          tester,
          find.text(
            'Đăng vào: Cộng đồng ${zh ? 'Tiếng Trung' : 'Tiếng Anh'} · $code',
          ),
        );
      });

      testWidgets('Create Group $code $mode banner contrast', (tester) async {
        await pumpPreviewRoute(
          tester,
          '/__preview/community/group/create/$language',
          mode: mode,
        );
        final label = find.text(
          'Ngôn ngữ nhóm: ${zh ? 'Tiếng Trung' : 'Tiếng Anh'}',
        );
        expectRenderedTextContrast(tester, label);
        expectRenderedTextContrast(tester, find.text(code));
        expectRenderedIconContrast(tester, find.byIcon(Icons.language));
      });

      testWidgets('Groups $code $mode avatar and joined contrast', (
        tester,
      ) async {
        await pumpGroups(tester, language: language, mode: mode);
        final initials = find.text(zh ? 'HV' : 'IV');
        final avatar = tester.widget<CircleAvatar>(
          find
              .ancestor(of: initials, matching: find.byType(CircleAvatar))
              .first,
        );
        expectTextAgainstColor(tester, initials, avatar.backgroundColor!);
        final joined = find.text('Đã vào').first;
        final chip = tester.widget<Chip>(
          find.ancestor(of: joined, matching: find.byType(Chip)).first,
        );
        expectTextAgainstColor(tester, joined, chip.backgroundColor!);
      });

      testWidgets('Post Detail $code $mode language chip contrast', (
        tester,
      ) async {
        await pumpPreviewRoute(
          tester,
          '/__preview/community/post/$language/$language-tip',
          mode: mode,
        );
        final badge = find.text(code);
        final chip = tester.widget<Chip>(
          find.ancestor(of: badge, matching: find.byType(Chip)).first,
        );
        expectTextAgainstColor(tester, badge, chip.backgroundColor!);
      });

      testWidgets('Join Group $code $mode badges contrast', (tester) async {
        await pumpPreviewRoute(
          tester,
          '/__preview/community/group/join/$language',
          mode: mode,
        );
        expectRenderedTextContrast(
          tester,
          find.text('$code ${zh ? 'Tiếng Trung' : 'Tiếng Anh'}'),
        );
        expectFilledButtonTextContrast(tester, find.text('Tìm'));
        await tester.enterText(
          find.byKey(const ValueKey('group-invite-code')),
          'LINGO-$code-4829',
        );
        await tester.tap(find.text('Tìm'));
        await tester.pumpAndSettle();
        expectRenderedTextContrast(tester, find.text('Đã tìm thấy nhóm'));
        expectRenderedTextContrast(tester, find.text(code));
        expectRenderedIconContrast(
          tester,
          find.byIcon(Icons.menu_book_outlined),
        );
      });

      testWidgets('Chat $code $mode avatar, chip and status contrast', (
        tester,
      ) async {
        await pumpPreviewRoute(
          tester,
          '/__preview/community/chat/$language/${zh ? 'mai-linh' : 'lan-anh'}',
          mode: mode,
        );
        final initials = find.text(zh ? 'ML' : 'LA');
        final avatar = tester.widget<CircleAvatar>(
          find
              .ancestor(of: initials, matching: find.byType(CircleAvatar))
              .first,
        );
        expectTextAgainstColor(tester, initials, avatar.backgroundColor!);
        final badge = find.text(code);
        final chip = tester.widget<Chip>(
          find.ancestor(of: badge, matching: find.byType(Chip)).first,
        );
        expectTextAgainstColor(tester, badge, chip.backgroundColor!);
        final status = find.text('Đang hoạt động · Cùng học $code');
        final surface = Theme.of(tester.element(status)).colorScheme.surface;
        expectTextAgainstColor(tester, status, surface);
      });
    }
  }
}

Future<void> pumpGroups(
  WidgetTester tester, {
  String language = 'en',
  ThemeMode mode = ThemeMode.dark,
}) async {
  await pumpPreviewRoute(tester, '/__preview/community/$language', mode: mode);
  await tester.tap(find.text('Nhóm học'));
  await tester.pumpAndSettle();
}

Future<void> pumpPreviewRoute(
  WidgetTester tester,
  String route, {
  ThemeMode mode = ThemeMode.dark,
}) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
  await tester.pumpAndSettle();
  final context = tester.element(find.byType(Scaffold));
  ProviderScope.containerOf(context)
      .read(appThemeModeProvider.notifier)
      .apply(mode);
  GoRouter.of(context).go(route);
  await tester.pumpAndSettle();
}

void expectRenderedTextContrast(WidgetTester tester, Finder label) {
  final decoratedBox = tester.widget<DecoratedBox>(
    find.ancestor(of: label, matching: find.byType(DecoratedBox)).first,
  );
  final background = (decoratedBox.decoration as BoxDecoration).color;
  expect(background, isNotNull);
  expectTextAgainstColor(tester, label, background!);
}

void expectRenderedIconContrast(WidgetTester tester, Finder icon) {
  final element = tester.element(icon);
  final foreground =
      tester.widget<Icon>(icon).color ?? IconTheme.of(element).color;
  final decoratedBox = tester.widget<DecoratedBox>(
    find.ancestor(of: icon, matching: find.byType(DecoratedBox)).first,
  );
  final background = (decoratedBox.decoration as BoxDecoration).color;
  expect(background, isNotNull);
  final ratio = contrastRatio(foreground!, background!);
  expect(
    ratio,
    greaterThanOrEqualTo(3),
    reason: 'Rendered icon contrast: $ratio',
  );
}

void expectFilledButtonTextContrast(WidgetTester tester, Finder label) {
  final button = tester.widget<FilledButton>(
    find.ancestor(of: label, matching: find.byType(FilledButton)).first,
  );
  final background = button.style!.backgroundColor!.resolve({})!;
  expectTextAgainstColor(tester, label, background);
}

void expectTextAgainstColor(
  WidgetTester tester,
  Finder label,
  Color background,
) {
  final element = tester.element(label);
  final widget = tester.widget<Text>(label);
  final foreground =
      widget.style?.color ?? DefaultTextStyle.of(element).style.color;
  expect(foreground, isNotNull);
  final ratio = contrastRatio(foreground!, background);
  expect(
    ratio,
    greaterThanOrEqualTo(4.5),
    reason: 'Rendered text contrast: $ratio',
  );
}

double contrastRatio(Color a, Color b) {
  final light = a.computeLuminance();
  final dark = b.computeLuminance();
  return (light > dark ? light + 0.05 : dark + 0.05) /
      (light > dark ? dark + 0.05 : light + 0.05);
}
