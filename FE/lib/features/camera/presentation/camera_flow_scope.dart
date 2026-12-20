final class CameraFlowScope {
  const CameraFlowScope(
    this.accountId,
    this.sessionId,
    this.environmentId,
    this.contextVersion,
  );
  final String accountId, sessionId, environmentId, contextVersion;

  @override
  bool operator ==(Object other) =>
      other is CameraFlowScope &&
      accountId == other.accountId &&
      sessionId == other.sessionId &&
      environmentId == other.environmentId &&
      contextVersion == other.contextVersion;

  @override
  int get hashCode =>
      Object.hash(accountId, sessionId, environmentId, contextVersion);
}

bool cameraFlowScopeMatches(CameraFlowScope origin, CameraFlowScope current) =>
    origin == current;
