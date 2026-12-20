import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/features/vocabulary/presentation/library_error_message.dart';
import 'package:app_learning_language/features/vocabulary/domain/library_repository.dart';
import 'package:app_learning_language/l10n/app_localizations_vi.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('malformed mutation response keeps outcome unknown', () {
    final strings = AppLocalizationsVi();
    expect(
      libraryMutationErrorMessage(const LibraryContractException(), strings),
      contains('chưa xác định'),
    );
    expect(
      libraryMutationErrorMessage(
        const BackendApiException(kind: BackendFailureKind.invalidResponse),
        strings,
      ),
      contains('chưa xác định'),
    );
  });
  test('V07 duplicate review gap is shown as an explicit blocked edit', () {
    final strings = AppLocalizationsVi();
    expect(
      libraryMutationErrorMessage(
        const BackendApiException(
          kind: BackendFailureKind.conflict,
          code: 'DUPLICATE_REVIEW_REQUIRED',
        ),
        strings,
      ),
      strings.savedEditDuplicateBlocked,
    );
  });
  test(
    'Library maps outcome unknown separately from stale version and network',
    () {
      final strings = AppLocalizationsVi();
      expect(
        libraryErrorMessage(
          const BackendApiException(
            kind: BackendFailureKind.timeout,
            outcomeUnknown: true,
          ),
          strings,
        ),
        contains('chưa xác định'),
      );
      expect(
        libraryErrorMessage(
          const BackendApiException(
            kind: BackendFailureKind.preconditionFailed,
            code: 'VERSION_CONFLICT',
          ),
          strings,
        ),
        contains('phiên bản'),
      );
      expect(
        libraryErrorMessage(
          const BackendApiException(
            kind: BackendFailureKind.conflict,
            code: 'CONTEXT_INVALIDATED',
          ),
          strings,
        ),
        contains('Môi trường'),
      );
      expect(
        libraryErrorMessage(
          const BackendApiException(kind: BackendFailureKind.network),
          strings,
        ),
        contains('mạng'),
      );
    },
  );
}
