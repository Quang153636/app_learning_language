import '../../../core/networking/backend_api_client.dart';
import '../domain/learning_calendar_repository.dart';

export '../domain/learning_calendar_repository.dart';

final class CalendarContractException implements Exception {
  const CalendarContractException();
  @override
  String toString() => 'CalendarContractException';
}

/// Account-scoped P04/P05. Backend owns logical days and all earned credit.
final class LearningCalendarRemoteRepository
    implements LearningCalendarRepository {
  const LearningCalendarRemoteRepository(this._client);
  final BackendApiClient _client;

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final _ordinal = RegExp(r'^(0|[1-9][0-9]*)$');

  @override
  Future<LearningCalendar> read() async {
    final response = await _client.send(
      const BackendRequest(
        method: 'GET',
        path: '/me/learning-calendar',
        requiresSession: true,
      ),
    );
    return _parse(response);
  }

  @override
  Future<LearningCalendar> changeTimezone(
    String zone,
    int expectedVersion,
  ) async {
    if (zone.isEmpty || expectedVersion < 1) {
      throw const CalendarContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'PUT',
        path: '/me/learning-timezone',
        requiresSession: true,
        ifMatch: '"calendar-$expectedVersion"',
        jsonBody: {'zone': zone},
      ),
    );
    return _parse(response);
  }

  static LearningCalendar _parse(BackendResponse response) {
    if (response.status != 200 || response.data is! Map<String, dynamic>) {
      throw const CalendarContractException();
    }
    final body = response.data! as Map<String, dynamic>;
    final version = body['version'];
    if (version is! int ||
        version < 1 ||
        response.etag != '"calendar-$version"') {
      throw const CalendarContractException();
    }
    final currentZone = _string(body['currentZone']);
    final pendingZone = _optionalString(body['pendingZone']);
    final start = _optionalDate(body['transitionStartedAt']);
    final end = _optionalDate(body['transitionEndsAt']);
    if ((pendingZone == null) != (start == null) ||
        (start == null) != (end == null) ||
        (start != null && !end!.isAfter(start))) {
      throw const CalendarContractException();
    }
    CalendarDay? day;
    if (body['currentDay'] != null) {
      final raw = body['currentDay'];
      if (raw is! Map<String, dynamic>) throw const CalendarContractException();
      final ordinal = _string(raw['ordinal']);
      final dayStart = _date(raw['startsAt']);
      final dayEnd = _date(raw['endsAt']);
      if (!_ordinal.hasMatch(ordinal) ||
          !dayEnd.isAfter(dayStart) ||
          raw['transition'] is! bool) {
        throw const CalendarContractException();
      }
      day = CalendarDay(
        id: _string(raw['id'], pattern: _uuid),
        ordinal: ordinal,
        startsAt: dayStart,
        endsAt: dayEnd,
        zone: _string(raw['zone']),
        transition: raw['transition'] as bool,
      );
    }
    return LearningCalendar(
      currentZone: currentZone,
      pendingZone: pendingZone,
      transitionStartedAt: start,
      transitionEndsAt: end,
      version: version,
      currentDay: day,
    );
  }

  static String _string(Object? value, {RegExp? pattern}) {
    if (value is! String ||
        value.isEmpty ||
        (pattern != null && !pattern.hasMatch(value))) {
      throw const CalendarContractException();
    }
    return value;
  }

  static String? _optionalString(Object? value) =>
      value == null ? null : _string(value);
  static DateTime _date(Object? value) {
    if (value is! String) throw const CalendarContractException();
    final date = DateTime.tryParse(value);
    if (date == null || !date.isUtc) throw const CalendarContractException();
    return date;
  }

  static DateTime? _optionalDate(Object? value) =>
      value == null ? null : _date(value);
}
