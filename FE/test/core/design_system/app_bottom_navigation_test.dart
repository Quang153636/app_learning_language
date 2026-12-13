import 'dart:ui' show Tristate;

import 'package:app_learning_language/core/design_system/components/app_bottom_navigation.dart';
import 'package:app_learning_language/app/app.dart';
import 'package:app_learning_language/core/design_system/theme/app_theme.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) {
    testWidgets('all four app call sites expose one selected tab', (
      tester,
    ) async {
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();
      final router = GoRouter.of(tester.element(find.byType(Scaffold)));
      for (final (route, label) in [
        ('home', 'Trang chủ'),
        ('community', 'Cộng đồng'),
        ('library', 'Học tập'),
        ('profile', 'Cá nhân'),
      ]) {
        router.go('/__preview/$route/zh?goalEn=20&goalZh=5');
        await tester.pumpAndSettle();
        expect(find.byType(AppBottomNavigation), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AppBottomNavigation),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics &&
                  widget.properties.selected == true &&
                  widget.properties.label == label,
            ),
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets('Library and Profile camera return to their ZH source', (
      tester,
    ) async {
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();
      final router = GoRouter.of(tester.element(find.byType(Scaffold)));
      for (final route in ['library', 'profile']) {
        router.go('/__preview/$route/zh?goalEn=20&goalZh=5');
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(AppBottomNavigation),
            matching: find.byIcon(Icons.camera_alt_outlined),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('ZH Tiếng Trung'), findsOneWidget);
        expect(find.text('Tạo từ vựng'), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();
        expect(find.byType(AppBottomNavigation), findsOneWidget);
      }
    });
  }

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets('navigation remains readable in ${theme.brightness}', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            bottomNavigationBar: AppBottomNavigation(
              selectedTab: AppBottomTab.community,
              onHome: () {},
              onLearning: () {},
              onCamera: () {},
              onCommunity: () {},
              onProfile: () {},
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Cộng đồng'), findsOneWidget);
      expect(find.byIcon(Icons.camera_alt_outlined), findsOneWidget);
    });
  }

  testWidgets(
    'selected tab is announced and camera and tabs invoke callbacks',
    (tester) async {
      final tapped = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            bottomNavigationBar: AppBottomNavigation(
              selectedTab: AppBottomTab.learning,
              onHome: () => tapped.add('home'),
              onLearning: () => tapped.add('learning'),
              onCamera: () => tapped.add('camera'),
              onCommunity: () => tapped.add('community'),
              onProfile: () => tapped.add('profile'),
            ),
          ),
        ),
      );
      expect(find.byType(AppBottomNavigation), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.selected == true,
        ),
        findsOneWidget,
      );
      final homeSemantics = tester.getSemantics(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && widget.properties.label == 'Trang chủ',
        ),
      );
      expect(
        homeSemantics.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
      );
      final learningSemantics = tester.getSemantics(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && widget.properties.label == 'Học tập',
        ),
      );
      expect(
        learningSemantics.getSemanticsData().flagsCollection.isSelected,
        Tristate.isTrue,
      );
      await tester.tap(find.text('Trang chủ'));
      await tester.tap(find.byIcon(Icons.camera_alt_outlined));
      await tester.tap(find.text('Cộng đồng'));
      expect(tapped, ['home', 'camera', 'community']);
    },
  );

  for (final size in [const Size(320, 640), const Size(640, 320)]) {
    testWidgets('all tabs remain usable at 200% on $size', (tester) async {
      await tester.binding.setSurfaceSize(size);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(() {
        tester.binding.setSurfaceSize(null);
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            bottomNavigationBar: AppBottomNavigation(
              selectedTab: AppBottomTab.profile,
              onHome: () {},
              onLearning: () {},
              onCamera: () {},
              onCommunity: () {},
              onProfile: () {},
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      for (final label in ['Trang chủ', 'Học tập', 'Cộng đồng', 'Cá nhân']) {
        expect(find.text(label).hitTestable(), findsOneWidget);
        final target = find
            .ancestor(of: find.text(label), matching: find.byType(InkWell))
            .first;
        final targetSize = tester.getSize(target);
        expect(targetSize.width, greaterThanOrEqualTo(48));
        expect(targetSize.height, greaterThanOrEqualTo(48));
      }
    });
  }
}
