final class CalendarDay {
  const CalendarDay({
    required this.id,
    required this.ordinal,
    required this.startsAt,
    required this.endsAt,
    required this.zone,
    required this.transition,
  });
  final String id, ordinal, zone;
  final DateTime startsAt, endsAt;
  final bool transition;
}

final class LearningCalendar {
  const LearningCalendar({
    required this.currentZone,
    required this.pendingZone,
    required this.transitionStartedAt,
    required this.transitionEndsAt,
    required this.version,
    required this.currentDay,
  });
  final String currentZone;
  final String? pendingZone;
  final DateTime? transitionStartedAt, transitionEndsAt;
  final int version;
  final CalendarDay? currentDay;
}

abstract interface class LearningCalendarRepository {
  Future<LearningCalendar> read();
  Future<LearningCalendar> changeTimezone(String zone, int expectedVersion);
}
