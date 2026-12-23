final class CommunityBlockState {
  const CommunityBlockState({
    required this.accountId,
    required this.active,
    required this.version,
  });
  final String accountId;
  final bool active;
  final int version;
}

final class CommunityBlockPage {
  const CommunityBlockPage({required this.items, required this.nextCursor});
  final List<CommunityBlockState> items;
  final String? nextCursor;
}

/// Account-wide reciprocal blocks. The caller supplies a real target Account ID.
abstract interface class CommunityBlockRepository {
  Future<CommunityBlockPage> list({String? cursor});
  Future<CommunityBlockState> exact(String accountId);
  Future<CommunityBlockState> block(String accountId, int expectedVersion);
  Future<void> unblock(String accountId, int expectedVersion);
}
