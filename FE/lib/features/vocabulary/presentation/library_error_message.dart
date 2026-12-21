import '../../../core/networking/backend_api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/library_repository.dart';
import '../domain/library_deletion_repository.dart';

String libraryMutationErrorMessage(Object error, AppLocalizations strings) {
  if (error is LibraryContractException ||
      error is LibraryDeletionContractException ||
      error is BackendApiException &&
          (error.outcomeUnknown ||
              error.kind == BackendFailureKind.invalidResponse ||
              error.kind == BackendFailureKind.serverError)) {
    return strings.localLibraryErrorUnknown;
  }
  return libraryErrorMessage(error, strings);
}

String libraryErrorMessage(Object error, AppLocalizations strings) {
  if (error is! BackendApiException) {
    return strings.localLibraryErrorInvalidResponse;
  }
  if (error.outcomeUnknown) {
    return strings.localLibraryErrorUnknown;
  }
  if (error.code == 'DUPLICATE_REVIEW_REQUIRED') {
    return strings.savedEditDuplicateBlocked;
  }
  if (error.code == 'CONTEXT_INVALIDATED') {
    return strings.localLibraryErrorContext;
  }
  if (error.kind == BackendFailureKind.preconditionFailed ||
      error.code == 'VERSION_CONFLICT') {
    return strings.localLibraryErrorVersion;
  }
  if (error.kind == BackendFailureKind.network ||
      error.kind == BackendFailureKind.timeout ||
      error.kind == BackendFailureKind.serviceUnavailable) {
    return strings.localLibraryErrorNetwork;
  }
  if (error.kind == BackendFailureKind.invalidRequest) {
    return strings.localLibraryErrorInput;
  }
  if (error.kind == BackendFailureKind.forbidden ||
      error.kind == BackendFailureKind.unavailableResource) {
    return strings.localLibraryErrorAccess;
  }
  return strings.localLibraryErrorGeneral;
}
