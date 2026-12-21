import 'package:app_learning_language/core/design_system/components/app_bottom_navigation.dart';
import 'package:app_learning_language/core/design_system/components/app_environment_switch_chip.dart';
import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/auth/presentation/auth_session_controller.dart';
import 'package:app_learning_language/features/home/presentation/widgets/home_widgets.dart';
import 'package:app_learning_language/features/learning_environment/domain/learning_repository.dart';
import 'package:app_learning_language/features/learning_environment/presentation/learning_scope_controller.dart';
import 'package:app_learning_language/features/learning_environment/presentation/pages/choose_language_page.dart';
import 'package:app_learning_language/features/learning_environment/presentation/widgets/switch_environment_widgets.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/features/learning_environment/presentation/environment_deletion_provider.dart';
import 'package:app_learning_language/features/learning_environment/domain/environment_deletion_repository.dart';

class LocalLearningGatePage extends ConsumerStatefulWidget {
  const LocalLearningGatePage({super.key});
  @override
  ConsumerState<LocalLearningGatePage> createState() =>
      _LocalLearningGatePageState();
}

class _LocalLearningGatePageState extends ConsumerState<LocalLearningGatePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          ref.read(learningScopeControllerProvider).phase ==
              LearningPhase.idle) {
        ref.read(learningScopeControllerProvider.notifier).load();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    ref.listen(learningScopeControllerProvider, (previous, next) {
      if (!mounted) return;
      if (next.phase == LearningPhase.ready) context.go('/__local/home');
      if (next.phase == LearningPhase.empty) {
        context.go('/__local/choose-language');
      }
      if (next.phase == LearningPhase.needsSelection) {
        context.go('/__local/switch-language');
      }
    });
    final state = ref.watch(learningScopeControllerProvider);
    if (state.phase == LearningPhase.ready ||
        state.phase == LearningPhase.empty ||
        state.phase == LearningPhase.needsSelection) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.go(switch (state.phase) {
            LearningPhase.ready => '/__local/home',
            LearningPhase.needsSelection => '/__local/switch-language',
            _ => '/__local/choose-language',
          });
        }
      });
    }
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.phase == LearningPhase.loading ||
                      state.phase == LearningPhase.idle)
                    const Center(child: CircularProgressIndicator()),
                  const SizedBox(height: AppSpacing.md),
                  Text(switch (state.phase) {
                    LearningPhase.error => strings.localLearningError,
                    LearningPhase.outcomeUnknown =>
                      strings.localLearningUnknown,
                    _ => strings.localLearningLoading,
                  }, textAlign: TextAlign.center),
                  if (state.phase == LearningPhase.error ||
                      state.phase == LearningPhase.outcomeUnknown) ...[
                    const SizedBox(height: AppSpacing.md),
                    ElevatedButton(
                      onPressed: () => ref
                          .read(learningScopeControllerProvider.notifier)
                          .reconcile(),
                      child: Text(strings.localLearningRetry),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LocalChooseLanguagePage extends ConsumerWidget {
  const LocalChooseLanguagePage({super.key, this.initialLanguageCode});
  final String? initialLanguageCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(learningScopeControllerProvider);
    final strings = AppLocalizations.of(context);
    return ChooseLanguagePage(
      allowAllLanguages: true,
      initialLanguageCode: initialLanguageCode,
      submitting: state.phase == LearningPhase.loading,
      onBack: () {
        if (state.phase == LearningPhase.ready) {
          context.go('/__local/switch-language');
        } else {
          _confirmLogout(context, ref, strings);
        }
      },
      onContinue: (language, goal) async {
        if (state.environments.any((item) => item.language == language)) {
          _notice(context, strings.localChooseExisting);
          return;
        }
        String? zone;
        if (state.phase == LearningPhase.empty) {
          zone = await _confirmZone(context, strings);
          if (zone == null || !context.mounted) return;
        }
        await ref
            .read(learningScopeControllerProvider.notifier)
            .create(
              language: language,
              goal: goal,
              confirmedLearningZone: zone,
            );
        if (context.mounted) {
          final next = ref.read(learningScopeControllerProvider);
          if (next.phase == LearningPhase.ready &&
              next.active?.language == language) {
            context.go('/__local/home');
          }
        }
      },
    );
  }

  Future<String?> _confirmZone(
    BuildContext context,
    AppLocalizations strings,
  ) => showDialog<String>(
    context: context,
    builder: (_) => _LearningZoneDialog(strings: strings),
  );
}

class _LearningZoneDialog extends StatefulWidget {
  const _LearningZoneDialog({required this.strings});
  final AppLocalizations strings;
  @override
  State<_LearningZoneDialog> createState() => _LearningZoneDialogState();
}

class _LearningZoneDialogState extends State<_LearningZoneDialog> {
  final controller = TextEditingController();
  bool invalid = false;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.strings.localChooseZoneTitle),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.strings.localChooseZoneBody),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: widget.strings.localChooseZoneLabel,
              errorText: invalid ? widget.strings.localChooseZoneInvalid : null,
            ),
            autocorrect: false,
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(widget.strings.localChooseCancel),
      ),
      TextButton(
        onPressed: () {
          final zone = controller.text.trim();
          if (RegExp(r'^[A-Za-z_]+(?:/[A-Za-z_+-]+)+$').hasMatch(zone)) {
            Navigator.pop(context, zone);
          } else {
            setState(() => invalid = true);
          }
        },
        child: Text(widget.strings.localChooseZoneConfirm),
      ),
    ],
  );
}

class LocalHomePage extends ConsumerWidget {
  const LocalHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(learningScopeControllerProvider);
    final active = state.active;
    final progress = state.progress;
    final statistics = state.statistics;
    if (state.phase != LearningPhase.ready ||
        active == null ||
        progress == null ||
        statistics == null) {
      return const LocalLearningGatePage();
    }
    final strings = AppLocalizations.of(context);
    final name = switch (active.language) {
      'EN' => strings.chooseLanguageEnglish,
      'ZH' => strings.chooseLanguageChinese,
      'JA' => strings.chooseLanguageJapanese,
      'KO' => strings.chooseLanguageKorean,
      _ => active.language,
    };
    final isChinese = active.language == 'ZH';
    void pending() => _notice(context, strings.localHomeFeaturePending);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ref
                    .read(learningScopeControllerProvider.notifier)
                    .reconcile(),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final stacked =
                            constraints.maxWidth < 300 ||
                            MediaQuery.textScalerOf(context).scale(14) > 18;
                        final compactChip = constraints.maxWidth < 340;
                        final greeting = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.localHomeGreeting,
                              style: AppTypography.bodyStrong.copyWith(
                                height: 1.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              strings.homeEnvironment(name),
                              style: AppTypography.caption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        );
                        final chip = AppEnvironmentSwitchChip(
                          label: '${active.language} $name',
                          isChinese: isChinese,
                          compact: compactChip,
                          onPressed: () =>
                              context.go('/__local/switch-language'),
                        );
                        final bell = IconButton(
                          onPressed: null,
                          tooltip: strings.localHomeFeaturePending,
                          icon: const Icon(Icons.notifications_none_rounded),
                        );
                        final avatar = CircleAvatar(
                          radius: 17,
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHigh,
                          child: Icon(
                            Icons.person_rounded,
                            size: 22,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        );
                        if (stacked) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  avatar,
                                  const SizedBox(width: AppSpacing.xs),
                                  Expanded(child: greeting),
                                  bell,
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Align(
                                alignment: Alignment.centerRight,
                                child: chip,
                              ),
                            ],
                          );
                        }
                        return Row(
                          children: [
                            avatar,
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(child: greeting),
                            const SizedBox(width: AppSpacing.xxs),
                            chip,
                            bell,
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width =
                            (constraints.maxWidth - AppSpacing.xs * 2) / 3;
                        return Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            SizedBox(
                              width: width,
                              child: MetricCard(
                                icon: Icons.local_fire_department_rounded,
                                iconColor: AppColors.streak,
                                value: strings.homeStreakDays(
                                  progress.streakDays,
                                ),
                                label: strings.homeStreakLabel,
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: MetricCard(
                                icon: Icons.bolt_rounded,
                                iconColor: AppColors.xp,
                                value: '${statistics.xpEarned}',
                                label: strings.homeXpLabel(name),
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: MetricCard(
                                icon: Icons.emoji_events_outlined,
                                iconColor: AppColors.rank,
                                value: '—',
                                label: strings.homeLeagueLabel(active.language),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    CameraHero(
                      languageCode: active.language,
                      strings: strings,
                      isChinese: isChinese,
                      onTap: null,
                      unavailableMessage: strings.localHomeCameraPending,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    strings.homeDailyGoalTitle,
                                    style: AppTypography.bodyStrong,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () =>
                                      _changeGoal(context, ref, strings),
                                  tooltip: strings.localHomeGoalChange,
                                  icon: const Icon(Icons.edit_outlined),
                                ),
                                IconButton(
                                  onPressed: () =>
                                      context.push('/__local/practice-history'),
                                  tooltip: strings.studyHistoryTitle,
                                  icon: const Icon(Icons.history),
                                ),
                                Text(
                                  strings.homeGoalProgress(
                                    progress.distinctItemsToday,
                                    progress.goalTarget,
                                  ),
                                  style: AppTypography.label.copyWith(
                                    color: AppColors.infoForeground,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Semantics(
                              label: strings.homeGoalProgressSemantics(
                                progress.distinctItemsToday,
                                progress.goalTarget,
                              ),
                              child: ExcludeSemantics(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                  child: LinearProgressIndicator(
                                    value:
                                        (progress.distinctItemsToday /
                                                progress.goalTarget)
                                            .clamp(0.0, 1.0),
                                    minHeight: 8,
                                    color: AppColors.progressFill,
                                    backgroundColor: AppColors.progressTrack,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                Expanded(
                                  child: GoalSummary(
                                    label: strings.localHomePracticedItems,
                                    value: statistics.distinctPracticedItems,
                                    warning: false,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: GoalSummary(
                                    label: strings.homeReviewDueLabel,
                                    value: progress.dueCount,
                                    warning: true,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '${strings.localHomeSavedItems}: ${statistics.savedItems}',
                              style: AppTypography.caption,
                            ),
                            if (active.pendingGoal != null) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                '${strings.localHomeGoalPending}: ${active.pendingGoal}',
                                style: AppTypography.caption,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.infoBackground,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.control,
                                ),
                              ),
                              child: const Icon(
                                Icons.style_outlined,
                                color: AppColors.infoForeground,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    strings.homeFlashcardReviewTitle,
                                    style: AppTypography.bodyStrong,
                                  ),
                                  Text(
                                    strings.homeFlashcardReviewDescription(
                                      progress.dueCount,
                                      name,
                                    ),
                                    style: AppTypography.caption,
                                  ),
                                  Text(
                                    strings.localHomeReviewPending,
                                    style: AppTypography.caption,
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(
                              height: AppSpacing.controlMinHeight,
                              child: FilledButton(
                                onPressed: null,
                                child: Text(strings.homeReviewAction),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        const gap = AppSpacing.xs;
                        final width = (constraints.maxWidth - gap) / 2;
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            SizedBox(
                              width: width,
                              child: CommunityCard(
                                onTap: null,
                                icon: Icons.workspace_premium_outlined,
                                iconColor: AppColors.streak,
                                topLabel: '—',
                                title: strings.homeLeagueLabel(active.language),
                                detail: strings.localHomeRankPending,
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: CommunityCard(
                                onTap: null,
                                icon: Icons.groups_2_outlined,
                                iconColor: AppColors.primary,
                                topLabel: '—',
                                title: strings.notificationCommunity,
                                detail: strings.localHomeCommunityPending,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            AppBottomNavigation(
              selectedTab: AppBottomTab.home,
              onHome: () {},
              onLearning: () => context.go('/__local/library'),
              onCamera: () => context.go('/__local/camera'),
              onCommunity: pending,
              onProfile: () => context.go('/__local/profile'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _changeGoal(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations strings,
  ) async {
    final goal = await showDialog<int>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(strings.localHomeGoalChange),
        children: [
          for (final value in [5, 10, 20])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, value),
              child: Text(strings.chooseLanguageGoalLabel(value)),
            ),
        ],
      ),
    );
    if (goal != null) {
      await ref.read(learningScopeControllerProvider.notifier).changeGoal(goal);
    }
  }
}

class LocalSwitchEnvironmentPage extends ConsumerStatefulWidget {
  const LocalSwitchEnvironmentPage({super.key});
  @override
  ConsumerState<LocalSwitchEnvironmentPage> createState() =>
      _LocalSwitchEnvironmentPageState();
}

class _LocalSwitchEnvironmentPageState
    extends ConsumerState<LocalSwitchEnvironmentPage> {
  String? selectedId;
  bool deleting = false;
  String? _deleteIntentKey;
  String? _deleteIntentFingerprint;

  bool _sameOrigin(
    LearningScopeState origin,
    String accountId,
    String sessionId,
  ) {
    final auth = ref.read(authSessionControllerProvider);
    final current = ref.read(learningScopeControllerProvider);
    return mounted &&
        auth.phase == AuthPhase.authenticated &&
        auth.canAccessLearningAt(ref.read(authClockProvider)()) &&
        auth.session?.accountId == accountId &&
        auth.session?.sessionId == sessionId &&
        current.accountId == origin.accountId &&
        current.sessionId == origin.sessionId &&
        current.contextVersion == origin.contextVersion;
  }

  Future<void> _deleteEnvironment(LearningEnvironment item) async {
    if (deleting) return;
    final origin = ref.read(learningScopeControllerProvider);
    final session = ref.read(authSessionControllerProvider).session;
    final etag = item.environmentEtag;
    if (session == null ||
        origin.contextVersion == null ||
        etag == null ||
        !origin.environments.any((value) => value.id == item.id) ||
        !_sameOrigin(origin, session.accountId, session.sessionId)) {
      return;
    }
    final strings = AppLocalizations.of(context);
    final others = origin.environments
        .where((value) => value.id != item.id)
        .toList();
    String? replacement;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(strings.localDeleteEnvironment),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(strings.localDeleteEnvironmentConfirm),
              if (item.active && others.isNotEmpty)
                DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    labelText: strings.localDeleteEnvironmentReplacement,
                  ),
                  items: [
                    for (final other in others)
                      DropdownMenuItem(
                        value: other.id,
                        child: Text(_languageName(other.language, strings)),
                      ),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => replacement = value),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(strings.localChooseCancel),
            ),
            TextButton(
              onPressed: item.active && others.isNotEmpty && replacement == null
                  ? null
                  : () => Navigator.pop(dialogContext, true),
              child: Text(strings.localDeleteConfirm),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true ||
        !_sameOrigin(origin, session.accountId, session.sessionId)) {
      return;
    }
    final passwordController = TextEditingController();
    String? password;
    try {
      if (!mounted) return;
      password = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(strings.localDeletePassword),
          content: TextField(
            controller: passwordController,
            obscureText: true,
            autofocus: true,
            decoration: InputDecoration(labelText: strings.localDeletePassword),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(strings.localChooseCancel),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, passwordController.text),
              child: Text(strings.localDeleteConfirm),
            ),
          ],
        ),
      );
    } finally {
      passwordController.dispose();
    }
    if (password == null ||
        password.isEmpty ||
        !_sameOrigin(origin, session.accountId, session.sessionId)) {
      return;
    }
    setState(() => deleting = true);
    try {
      final repository = ref.read(environmentDeletionRepositoryProvider);
      final grant = await repository.reauthenticate(password);
      password = null;
      if (!_sameOrigin(origin, session.accountId, session.sessionId) ||
          !grant.expiresAt.isAfter(DateTime.now().toUtc())) {
        return;
      }
      final fingerprint =
          '${session.accountId}|${session.sessionId}|${item.id}|${origin.contextVersion}|$etag|${replacement ?? ''}';
      if (_deleteIntentFingerprint != fingerprint) {
        _deleteIntentKey = null;
        _deleteIntentFingerprint = fingerprint;
      }
      _deleteIntentKey ??= ref.read(learningIntentKeyProvider)();
      final receipt = await repository.deleteEnvironment(
        environmentId: item.id,
        contextVersion: origin.contextVersion!,
        etag: etag,
        idempotencyKey: _deleteIntentKey!,
        grant: grant.grant,
        replacementEnvironmentId: replacement,
      );
      final expectedActive = item.active ? replacement : origin.active?.id;
      if (receipt.activeEnvironmentId != expectedActive ||
          (item.active && receipt.contextVersion == origin.contextVersion) ||
          (!item.active && receipt.contextVersion != origin.contextVersion)) {
        throw const EnvironmentDeletionContractException();
      }
      if (!_sameOrigin(origin, session.accountId, session.sessionId)) return;
      _deleteIntentKey = null;
      _deleteIntentFingerprint = null;
      await ref.read(authSessionControllerProvider.notifier).restore();
      if (!mounted) return;
      await ref.read(learningScopeControllerProvider.notifier).load();
      if (!mounted) return;
      setState(() => selectedId = null);
      _notice(
        context,
        receipt.status == 'COMPLETE_ACTIVE'
            ? strings.localDeleteEnvironmentComplete
            : !receipt.cleanupDueAt.isAfter(DateTime.now().toUtc())
            ? strings.localDeleteEnvironmentOverdue
            : strings.localDeleteEnvironmentPending,
      );
      final next = ref.read(learningScopeControllerProvider);
      if (next.phase == LearningPhase.empty) {
        context.go('/__local/choose-language');
      } else if (next.phase == LearningPhase.ready) {
        context.go('/__local/home');
      }
    } catch (error) {
      if (!_sameOrigin(origin, session.accountId, session.sessionId)) return;
      final unknown =
          error is EnvironmentDeletionContractException ||
          error is BackendApiException && error.outcomeUnknown;
      if (!unknown) {
        _deleteIntentKey = null;
        _deleteIntentFingerprint = null;
      }
      await ref.read(authSessionControllerProvider.notifier).restore();
      if (mounted) {
        await ref.read(learningScopeControllerProvider.notifier).load();
      }
      if (mounted) {
        _notice(
          context,
          unknown ? strings.localDeleteUnknown : strings.localDeleteFailed,
        );
      }
    } finally {
      password = null;
      if (mounted) setState(() => deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(learningScopeControllerProvider);
    final strings = AppLocalizations.of(context);
    if (!const {
      LearningPhase.ready,
      LearningPhase.needsSelection,
    }.contains(state.phase)) {
      return const LocalLearningGatePage();
    }
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SwitchEnvironmentHeader(
              strings: strings,
              onClose: () => state.phase == LearningPhase.needsSelection
                  ? _confirmLogout(context, ref, strings)
                  : context.go('/__local/home'),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  SwitchEnvironmentNotice(strings: strings),
                  const SizedBox(height: AppSpacing.md),
                  SwitchEnvironmentSectionLabel(
                    label: strings.switchEnvironmentActiveLabel,
                  ),
                  for (final item in state.environments.where(
                    (item) => item.active,
                  ))
                    _card(context, item, strings),
                  const SizedBox(height: AppSpacing.md),
                  SwitchEnvironmentSectionLabel(
                    label: strings.switchEnvironmentOtherLabel,
                  ),
                  for (final item in state.environments.where(
                    (item) => !item.active,
                  ))
                    _card(context, item, strings),
                  for (final code in const ['EN', 'ZH', 'JA', 'KO'])
                    if (!state.environments.any(
                      (item) => item.language == code,
                    ))
                      Card(
                        child: ListTile(
                          leading: EnvironmentLanguageBadge(
                            code: code,
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHigh,
                            foregroundColor: Theme.of(context)
                                .colorScheme
                                .onSurface,
                            filled: false,
                          ),
                          title: Text(_languageName(code, strings)),
                          subtitle: Text(strings.localSwitchAdd),
                          trailing: const Icon(Icons.add_circle_outline),
                          onTap: () => context.go(
                            '/__local/choose-language?language=$code',
                          ),
                        ),
                      ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: selectedId == null
                      ? null
                      : () async {
                          final target = selectedId!;
                          await ref
                              .read(learningScopeControllerProvider.notifier)
                              .switchTo(target);
                          if (!mounted || !context.mounted) return;
                          final next = ref.read(
                            learningScopeControllerProvider,
                          );
                          if (next.phase == LearningPhase.ready &&
                              next.active?.id == target) {
                            context.go('/__local/home');
                          }
                        },
                  child: Text(strings.localSwitchConfirm),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(
    BuildContext context,
    LearningEnvironment item,
    AppLocalizations strings,
  ) {
    final selected = selectedId == item.id;
    final tile = ListTile(
      key: ValueKey('local-environment-${item.language}'),
      leading: EnvironmentLanguageBadge(
        code: item.language,
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
        filled: item.active,
      ),
      title: Text(_languageName(item.language, strings)),
      subtitle: Text(
        strings.localSwitchSummary(
          item.progress.vocabularyTotal,
          item.progress.streakDays,
        ),
      ),
      trailing: Icon(
        item.active || selected ? Icons.check_circle : Icons.circle_outlined,
      ),
      selected: selected,
      onTap: item.active ? null : () => setState(() => selectedId = item.id),
    );
    final action = IconButton(
      onPressed: deleting ? null : () => _deleteEnvironment(item),
      icon: const Icon(Icons.delete_outline),
      tooltip: strings.localDeleteEnvironment,
    );
    return Card(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.3;
          if (compact) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                tile,
                Align(alignment: Alignment.centerRight, child: action),
              ],
            );
          }
          return Stack(
            children: [
              tile,
              Positioned(right: 64, top: 0, child: action),
            ],
          );
        },
      ),
    );
  }
}

String _languageName(String code, AppLocalizations strings) => switch (code) {
  'EN' => strings.switchEnvironmentEnglishName,
  'ZH' => strings.switchEnvironmentChineseName,
  'JA' => strings.switchEnvironmentJapaneseName,
  'KO' => strings.switchEnvironmentKoreanName,
  _ => code,
};

void _notice(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

Future<void> _confirmLogout(
  BuildContext context,
  WidgetRef ref,
  AppLocalizations strings,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(strings.localSessionLogout),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(strings.localChooseCancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(strings.localSessionLogout),
        ),
      ],
    ),
  );
  if (confirmed == true) {
    await ref
        .read(authSessionControllerProvider.notifier)
        .logout(allDevices: false);
  }
}
