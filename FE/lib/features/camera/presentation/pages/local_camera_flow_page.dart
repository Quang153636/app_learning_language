import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/networking/backend_api_client.dart';
import '../../../auth/presentation/auth_session_controller.dart';
import '../../../learning_environment/presentation/learning_scope_controller.dart';
import '../../../vocabulary/domain/vocabulary_draft_repository.dart';
import '../../../vocabulary/presentation/pages/vocabulary_result_page.dart';
import '../../domain/camera_image_source.dart';
import '../../domain/camera_repository.dart';
import '../camera_flow_providers.dart';
import '../camera_flow_scope.dart';
import '../camera_detection_status.dart';
import 'ai_camera_page.dart';

/// D7 internal fixture flow. The route is absent unless the local debug runtime is enabled.
class LocalCameraFlowPage extends ConsumerStatefulWidget {
  const LocalCameraFlowPage({super.key});

  @override
  ConsumerState<LocalCameraFlowPage> createState() =>
      _LocalCameraFlowPageState();
}

class _LocalCameraFlowPageState extends ConsumerState<LocalCameraFlowPage> {
  CameraFlowScope? _origin;
  int _generation = 0;
  bool _busy = false;
  bool _hardStop = false;
  bool _showDraft = false;
  String _status = 'Chọn chụp ảnh để kiểm thử fixture local.';
  Uint8List? _image;
  CameraRequestState? _request;
  VocabularyDraftState? _draft;
  String? _saveIntent;

  CameraFlowScope? _currentScope() {
    final auth = ref.read(authSessionControllerProvider);
    final learning = ref.read(learningScopeControllerProvider);
    if (!auth.canAccessLearningAt(ref.read(authClockProvider)()) ||
        learning.phase != LearningPhase.ready ||
        auth.session == null ||
        learning.active == null ||
        learning.contextVersion == null) {
      return null;
    }
    return CameraFlowScope(
      auth.session!.accountId,
      auth.session!.sessionId,
      learning.active!.id,
      learning.contextVersion!,
    );
  }

  bool _current(int generation) =>
      mounted &&
      generation == _generation &&
      _origin != null &&
      cameraFlowScopeMatches(
        _origin!,
        _currentScope() ?? const CameraFlowScope('', '', '', ''),
      );

  void _clearImage() {
    final bytes = _image;
    _image = null;
    if (bytes != null) unawaited(MemoryImage(bytes).evict());
  }

  @override
  void initState() {
    super.initState();
    _origin = _currentScope();
  }

  @override
  void dispose() {
    _generation++;
    _clearImage();
    super.dispose();
  }

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _fail(Object error, int generation) async {
    if (!_current(generation)) return;
    if (error is BackendApiException &&
        error.kind == BackendFailureKind.unauthenticated) {
      await ref
          .read(authSessionControllerProvider.notifier)
          .invalidateProtectedSession(
            accountId: _origin!.accountId,
            sessionId: _origin!.sessionId,
          );
      return;
    }
    final code = error is BackendApiException ? error.code : null;
    final unknown =
        error is BackendApiException && error.outcomeUnknown ||
        code == 'OUTCOME_UNKNOWN';
    if (!unknown) _saveIntent = null;
    setState(() {
      _busy = false;
      _hardStop = unknown;
      _status = unknown
          ? 'Kết quả request chưa xác định. Dừng thao tác; không tự gửi lại.'
          : code == 'DEVELOPMENT_FIXTURE_UNAVAILABLE'
          ? 'Ảnh chưa đăng ký trong fixture local.'
          : 'Backend không hoàn tất thao tác: ${code ?? 'lỗi kết nối hoặc dữ liệu'}.';
    });
    _notice(_status);
  }

  Future<void> _capture() async {
    if (_busy || _hardStop || _origin == null || _currentScope() != _origin) {
      return;
    }
    setState(() => _busy = true);
    final sampleEnabled =
        kDebugMode && const bool.fromEnvironment('LINGOLENS_D7_DEBUG_SAMPLE');
    bool useSample = false;
    if (sampleEnabled) {
      final choice = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Nguồn ảnh kiểm thử'),
          content: const Text(
            'Ảnh mẫu synthetic local dùng để kiểm thử lưu từ vựng. '
            'Ảnh chụp phần cứng chỉ kiểm thử upload và lỗi ảnh chưa đăng ký.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Chụp ảnh'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Ảnh mẫu local'),
            ),
          ],
        ),
      );
      if (choice == null || !mounted) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      useSample = choice;
    }
    CapturedCameraImage? image;
    try {
      image = await ref
          .read(
            useSample
                ? debugSampleCameraSourceProvider
                : deviceCameraSourceProvider,
          )
          .capture();
    } catch (error) {
      if (mounted) setState(() => _busy = false);
      _notice('Không thể đọc ảnh kiểm thử hợp lệ.');
      return;
    }
    if (image == null || !mounted || _currentScope() != _origin) {
      if (mounted) setState(() => _busy = false);
      return;
    }
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Xác nhận xử lý ảnh'),
        content: Text(
          useSample
              ? 'Đây là ảnh mẫu synthetic local. Ảnh chỉ gửi đến Backend local '
                    'để nhận diện bằng fixture; không gửi Cloud.'
              : 'Ảnh chụp chỉ gửi đến Backend local để kiểm thử fixture; '
                    'không gửi Cloud. Ảnh chưa đăng ký sẽ trả lỗi rõ ràng.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted || _currentScope() != _origin) {
      if (mounted) setState(() => _busy = false);
      return;
    }
    final generation = ++_generation;
    final previous = _request;
    if (previous != null &&
        !const {
          'CANCELED',
          'INVALIDATED',
          'EXPIRED',
          'NO_RESULT',
        }.contains(previous.status)) {
      try {
        await ref
            .read(cameraRepositoryProvider)
            .cancel(previous.id, _origin!.contextVersion, previous.version);
      } catch (error) {
        await _fail(error, generation);
        return;
      }
      if (!_current(generation)) return;
    }
    _clearImage();
    setState(() {
      _busy = true;
      _showDraft = false;
      _draft = null;
      _request = null;
      _image = image!.bytes;
      _status = 'Đang gửi ảnh đến Backend local…';
    });
    try {
      final request = await ref
          .read(cameraRepositoryProvider)
          .submit(
            environmentId: _origin!.environmentId,
            contextVersion: _origin!.contextVersion,
            intentKey: ref.read(learningIntentKeyProvider)(),
            imageBytes: image.bytes,
            mediaType: image.mediaType,
          );
      if (!_current(generation)) return;
      setState(() {
        _request = request;
        _status = 'Đang chờ nhận diện fixture…';
      });
      await _pollCamera(generation, request);
    } catch (error) {
      await _fail(error, generation);
    }
  }

  Future<void> _pollCamera(int generation, CameraRequestState request) async {
    var current = request;
    while (_current(generation) &&
        const {'PENDING', 'PROCESSING'}.contains(current.status)) {
      if (!current.useExpiresAt.isAfter(DateTime.now())) {
        setState(() {
          _busy = false;
          _status = 'Ảnh đã hết hạn sử dụng.';
        });
        return;
      }
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!_current(generation)) return;
      current = await ref
          .read(cameraRepositoryProvider)
          .read(current.id, _origin!.contextVersion);
      if (!_current(generation)) return;
      setState(() => _request = current);
    }
    if (!_current(generation)) return;
    setState(() {
      _busy = false;
      _hardStop = current.failureCode == 'OUTCOME_UNKNOWN';
      _status = cameraDetectionStatus(current.status, current.failureCode);
    });
  }

  Future<void> _retryOrCapture() async {
    final request = _request;
    if (request == null ||
        cameraShouldCaptureNewImage(
          request.status,
          request.failureCode,
          _hardStop,
        )) {
      await _capture();
      return;
    }
    if (_busy || _origin == null || _currentScope() != _origin) return;
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _status = 'Đang thử lại nhận diện fixture…';
    });
    try {
      final next = await ref
          .read(cameraRepositoryProvider)
          .retry(request.id, _origin!.contextVersion, request.version);
      if (!_current(generation)) return;
      setState(() => _request = next);
      await _pollCamera(generation, next);
    } catch (error) {
      await _fail(error, generation);
    }
  }

  Future<void> _select(String candidateId) async {
    final request = _request;
    if (_busy ||
        _hardStop ||
        request == null ||
        !const {'DETECTED', 'SELECTED'}.contains(request.status) ||
        !request.candidates.any((c) => c.id == candidateId) ||
        _currentScope() != _origin) {
      return;
    }
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _status = 'Đang tạo bản nháp từ vựng…';
    });
    try {
      if (request.status == 'DETECTED') {
        await ref
            .read(cameraRepositoryProvider)
            .select(
              request.id,
              _origin!.contextVersion,
              request.version,
              candidateId,
            );
      } else if (request.selectedCandidateId != candidateId) {
        throw const CameraContractException();
      }
      if (!_current(generation)) return;
      final selected = await ref
          .read(cameraRepositoryProvider)
          .read(request.id, _origin!.contextVersion);
      if (!_current(generation)) return;
      setState(() => _request = selected);
      final draft = await ref
          .read(vocabularyDraftRepositoryProvider)
          .create(request.id, candidateId, _origin!.contextVersion);
      if (!_current(generation)) return;
      setState(() => _draft = draft);
      await _pollDraft(generation, draft);
    } catch (error) {
      await _fail(error, generation);
    }
  }

  Future<void> _pollDraft(int generation, VocabularyDraftState draft) async {
    var current = draft;
    while (_current(generation) && current.status == 'GENERATING') {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!_current(generation)) return;
      current = await ref
          .read(vocabularyDraftRepositoryProvider)
          .read(current.id, _origin!.contextVersion);
      if (!_current(generation)) return;
      setState(() => _draft = current);
    }
    if (!_current(generation)) return;
    if (current.status == 'READY' &&
        current.content != null &&
        current.environmentId == _origin!.environmentId &&
        current.sourceRequestId == _request?.id &&
        current.sourceCandidateId == _request?.selectedCandidateId &&
        current.language ==
            ref.read(learningScopeControllerProvider).active?.language) {
      setState(() {
        _busy = false;
        _showDraft = true;
      });
    } else {
      setState(() {
        _busy = false;
        _hardStop =
            current.failureCode == 'OUTCOME_UNKNOWN' ||
            current.status == 'READY';
        _status =
            'Không thể tạo bản nháp: ${current.failureCode ?? current.status}.';
      });
      _notice(_status);
    }
  }

  Future<void> _edit() async {
    final draft = _draft;
    if (_busy || draft?.content == null || _currentScope() != _origin) return;
    setState(() => _busy = true);
    final content = draft!.content!;
    final term = TextEditingController(text: content.term);
    final meaning = TextEditingController(text: content.meaningVi);
    final example = TextEditingController(text: content.exampleTarget);
    final exampleVi = TextEditingController(text: content.exampleVi);
    try {
      final approved = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Chỉnh sửa bản nháp'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: term,
                  decoration: const InputDecoration(labelText: 'Từ vựng'),
                ),
                TextField(
                  controller: meaning,
                  decoration: const InputDecoration(
                    labelText: 'Nghĩa tiếng Việt',
                  ),
                ),
                TextField(
                  controller: example,
                  decoration: const InputDecoration(labelText: 'Ví dụ'),
                ),
                TextField(
                  controller: exampleVi,
                  decoration: const InputDecoration(labelText: 'Dịch ví dụ'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Lưu bản nháp'),
            ),
          ],
        ),
      );
      if (approved != true || _currentScope() != _origin) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      final generation = ++_generation;
      try {
        final updated = await ref
            .read(vocabularyDraftRepositoryProvider)
            .edit(
              draft.id,
              _origin!.contextVersion,
              draft.version,
              DraftEdit(
                term: term.text,
                meaningVi: meaning.text,
                exampleTarget: example.text,
                exampleVi: exampleVi.text,
              ),
            );
        if (_current(generation)) {
          setState(() {
            _draft = updated;
            _busy = false;
          });
        }
      } catch (error) {
        await _fail(error, generation);
      }
    } finally {
      term.dispose();
      meaning.dispose();
      example.dispose();
      exampleVi.dispose();
    }
  }

  Future<DuplicateReview?> _reviewDuplicates(VocabularyDraftState draft) async {
    final reviewed = draft.duplicateCandidates
        .map((d) => ReviewedDuplicate(d.id, d.version))
        .toList();
    if (reviewed.isEmpty) {
      return const DuplicateReview(
        decision: DuplicateDecision.createNew,
        reviewedCandidates: [],
      );
    }
    return showDialog<DuplicateReview>(
      context: context,
      builder: (dialog) => SimpleDialog(
        title: const Text('Từ trùng đã tồn tại'),
        children: [
          for (final duplicate in draft.duplicateCandidates)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(
                dialog,
                DuplicateReview(
                  decision: DuplicateDecision.useExisting,
                  reviewedCandidates: reviewed,
                  existingItemId: duplicate.id,
                ),
              ),
              child: Text('Dùng từ hiện có: ${duplicate.term ?? duplicate.id}'),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(
              dialog,
              DuplicateReview(
                decision: DuplicateDecision.distinctSense,
                reviewedCandidates: reviewed,
              ),
            ),
            child: const Text('Lưu nghĩa khác thành từ mới'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Hủy'),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final draft = _draft;
    if (_busy || draft?.status != 'READY' || _currentScope() != _origin) return;
    setState(() => _busy = true);
    final review = await _reviewDuplicates(draft!);
    if (review == null || _currentScope() != _origin) {
      if (mounted) setState(() => _busy = false);
      return;
    }
    final generation = ++_generation;
    _saveIntent ??= ref.read(learningIntentKeyProvider)();
    try {
      final saved = await ref
          .read(vocabularyDraftRepositoryProvider)
          .save(
            draft.id,
            _origin!.contextVersion,
            draft.version,
            draft.sourceRequestId,
            draft.sourceCandidateId,
            review,
            const [],
            _saveIntent!,
          );
      if (!_current(generation) ||
          saved.environmentId != _origin!.environmentId) {
        return;
      }
      await ref
          .read(learningScopeControllerProvider.notifier)
          .refreshProgress();
      if (!_current(generation)) return;
      if (mounted) context.go('/__local/library');
    } catch (error) {
      if (error is BackendApiException &&
          const {
            'DUPLICATE_REVIEW_REQUIRED',
            'VERSION_CONFLICT',
          }.contains(error.code) &&
          _current(generation)) {
        try {
          final latest = await ref
              .read(vocabularyDraftRepositoryProvider)
              .read(draft.id, _origin!.contextVersion);
          if (_current(generation) &&
              latest.status == 'READY' &&
              latest.environmentId == _origin!.environmentId) {
            setState(() => _draft = latest);
          }
        } catch (_) {
          // Keep the error; a failed read does not authorize another save.
        }
      }
      await _fail(error, generation);
    }
  }

  Future<void> _close() async {
    final request = _request;
    final origin = _origin;
    ++_generation;
    _clearImage();
    if (mounted) context.go('/__local/home');
    if (request != null &&
        origin != null &&
        const {
          'PENDING',
          'PROCESSING',
          'DETECTED',
          'FAILED',
        }.contains(request.status) &&
        request.failureCode != 'OUTCOME_UNKNOWN' &&
        _currentScope() == origin) {
      try {
        await ref
            .read(cameraRepositoryProvider)
            .cancel(request.id, origin.contextVersion, request.version);
      } catch (_) {
        // The Backend TTL/cleanup worker remains authoritative.
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(learningScopeControllerProvider, (previous, next) {
      if (_origin != null && _currentScope() != _origin) {
        ++_generation;
        _clearImage();
        if (mounted) context.go('/__local/home');
      }
    });
    ref.listen(authSessionControllerProvider, (previous, next) {
      if (_origin != null && _currentScope() != _origin) {
        ++_generation;
        _clearImage();
        if (mounted) context.go('/login');
      }
    });
    final origin = _origin;
    if (origin == null || _currentScope() != origin) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_showDraft && _draft != null) {
      return VocabularyResultPage(
        preview: null,
        runtimeDraft: _draft,
        busy: _busy,
        onBack: () => setState(() => _showDraft = false),
        onEdit: _edit,
        onSave: _save,
        onScanAnother: _close,
        onFlashcard: () {},
      );
    }
    final request = _request;
    return AiCameraPage(
      languageCode: ref.read(learningScopeControllerProvider).active!.language,
      runtimeDetections:
          request?.candidates
              .map(
                (c) => CameraVisualDetection(
                  id: c.id,
                  label: c.label,
                  left: c.box.x1,
                  top: c.box.y1,
                  width: c.box.x2 - c.box.x1,
                  height: c.box.y2 - c.box.y1,
                ),
              )
              .toList() ??
          const [],
      runtimeImage: _image,
      runtimeImageWidth: request?.width,
      runtimeImageHeight: request?.height,
      runtimeStatus: _status,
      busy: _busy || _hardStop,
      onRetake: _retryOrCapture,
      onCreateVocabulary: _select,
      onClose: _close,
    );
  }
}
