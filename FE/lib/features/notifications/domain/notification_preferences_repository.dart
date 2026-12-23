final class NotificationPreferences {
  const NotificationPreferences({
    required this.learningEnabled,
    required this.communityEnabled,
    required this.version,
  });

  final bool learningEnabled;
  final bool communityEnabled;
  final int version;
}

abstract interface class NotificationPreferencesRepository {
  Future<NotificationPreferences> read();

  Future<NotificationPreferences> update({
    required int expectedVersion,
    bool? learningEnabled,
    bool? communityEnabled,
  });
}
