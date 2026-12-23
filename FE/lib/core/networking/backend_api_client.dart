import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'backend_transport_config.dart';

typedef BackendSessionTokenReader = Future<String?> Function();

enum BackendFailureKind {
  invalidRequest,
  sessionUnavailable,
  timeout,
  network,
  canceled,
  invalidResponse,
  unauthenticated,
  forbidden,
  unavailableResource,
  gone,
  conflict,
  preconditionFailed,
  preconditionRequired,
  rateLimited,
  payloadTooLarge,
  serviceUnavailable,
  serverError,
}

/// Safe error metadata only. Never retain a request body, response body or token.
final class BackendApiException implements Exception {
  const BackendApiException({
    required this.kind,
    this.status,
    this.code,
    this.correlationId,
    this.retry,
    this.outcomeUnknown = false,
  });

  final BackendFailureKind kind;
  final int? status;
  final String? code;
  final String? correlationId;
  final String? retry;
  final bool outcomeUnknown;

  @override
  String toString() =>
      'BackendApiException(${kind.name}, ${code ?? 'NO_CODE'})';
}

final class BackendRequest {
  const BackendRequest({
    required this.method,
    required this.path,
    this.query = const {},
    this.requiresSession = false,
    this.contextVersion,
    this.idempotencyKey,
    this.ifMatch,
    this.reauthenticationGrant,
    this.jsonBody,
    this.multipartBody,
  });

  final String method;
  final String path;
  final Map<String, String> query;
  final bool requiresSession;
  final String? contextVersion;
  final String? idempotencyKey;
  final String? ifMatch;
  final String? reauthenticationGrant;
  final Object? jsonBody;
  final BackendMultipartBody? multipartBody;
}

final class BackendMultipartBody {
  const BackendMultipartBody({
    required this.fields,
    required this.bytes,
    required this.filename,
    required this.mediaType,
  });
  final Map<String, String> fields;
  final Uint8List bytes;
  final String filename;
  final String mediaType;
}

final class BackendResponse {
  const BackendResponse({
    required this.status,
    required this.data,
    this.etag,
    this.location,
    this.correlationId,
  });

  final int status;
  final Object? data;
  final String? etag;
  final String? location;
  final String? correlationId;
}

/// A local Backend transport. Feature Data adapters own operation DTOs.
final class BackendApiClient {
  const BackendApiClient({
    required this.config,
    required this.httpClient,
    this.readSessionToken,
  });

  final BackendTransportConfig config;
  final http.Client httpClient;
  final BackendSessionTokenReader? readSessionToken;

  Future<BackendResponse> send(BackendRequest request) async {
    final response = await _sendHttp(
      request,
      accept: 'application/json, application/problem+json',
    );
    return _decodeJson(response);
  }

  /// Fetches bounded local fixture media through the same guarded transport.
  Future<Uint8List> sendAudio(BackendRequest request) async {
    if (request.method.toUpperCase() != 'GET' ||
        !request.requiresSession ||
        request.jsonBody != null ||
        request.multipartBody != null) {
      throw const BackendApiException(kind: BackendFailureKind.invalidRequest);
    }
    final response = await _sendHttp(
      request,
      accept: 'audio/wav, application/problem+json',
    );
    final correlationId = response.headers['x-correlation-id'];
    if (response.statusCode != 200 ||
        response.headers['content-type']
                ?.split(';')
                .first
                .trim()
                .toLowerCase() !=
            'audio/wav' ||
        !_validLocalPcmWav(response.bodyBytes)) {
      throw BackendApiException(
        kind: BackendFailureKind.invalidResponse,
        status: response.statusCode,
        correlationId: correlationId,
      );
    }
    return Uint8List.fromList(response.bodyBytes);
  }

  static bool _validLocalPcmWav(List<int> bytes) {
    if (bytes.length < 46 ||
        bytes.length > 1000000 ||
        String.fromCharCodes(bytes.sublist(0, 4)) != 'RIFF' ||
        String.fromCharCodes(bytes.sublist(8, 12)) != 'WAVE') {
      return false;
    }
    int u16(int at) => bytes[at] | bytes[at + 1] << 8;
    int u32(int at) => u16(at) | u16(at + 2) << 16;
    if (u32(4) + 8 != bytes.length) return false;
    var offset = 12;
    var format = false;
    var audio = false;
    while (offset + 8 <= bytes.length) {
      final name = String.fromCharCodes(bytes.sublist(offset, offset + 4));
      final size = u32(offset + 4);
      final start = offset + 8;
      if (start + size > bytes.length) return false;
      if (name == 'fmt ' && size >= 16) {
        format =
            u16(start) == 1 &&
            u16(start + 2) == 1 &&
            u32(start + 4) >= 8000 &&
            u32(start + 4) <= 48000 &&
            u16(start + 14) == 16;
      }
      if (name == 'data') audio = size >= 2 && size.isEven;
      offset = start + size + (size.isOdd ? 1 : 0);
    }
    return format && audio && offset == bytes.length;
  }

  Future<http.Response> _sendHttp(
    BackendRequest request, {
    required String accept,
  }) async {
    final method = request.method.toUpperCase();
    if (!const {'GET', 'POST', 'PUT', 'PATCH', 'DELETE'}.contains(method) ||
        !request.path.startsWith('/') ||
        request.path.startsWith('//') ||
        request.path.contains('?') ||
        request.path.contains('#') ||
        request.path.split('/').contains('..') ||
        (method == 'GET' &&
            (request.jsonBody != null || request.multipartBody != null)) ||
        (request.jsonBody != null && request.multipartBody != null) ||
        (request.multipartBody != null && method != 'POST')) {
      throw const BackendApiException(kind: BackendFailureKind.invalidRequest);
    }

    final uri = config.baseUri
        .resolve(request.path.substring(1))
        .replace(queryParameters: request.query.isEmpty ? null : request.query);
    if (uri.scheme != config.baseUri.scheme ||
        uri.authority != config.baseUri.authority ||
        !uri.path.startsWith(config.baseUri.path)) {
      throw const BackendApiException(kind: BackendFailureKind.invalidRequest);
    }

    final abort = Completer<void>();
    final http.BaseRequest message;
    if (request.multipartBody case final multipart?) {
      if (multipart.bytes.isEmpty ||
          multipart.filename.isEmpty ||
          !const {'image/jpeg', 'image/png'}.contains(multipart.mediaType) ||
          multipart.fields.isEmpty) {
        throw const BackendApiException(
          kind: BackendFailureKind.invalidRequest,
        );
      }
      final upload = http.AbortableMultipartRequest(
        method,
        uri,
        abortTrigger: abort.future,
      );
      upload.fields.addAll(multipart.fields);
      upload.files.add(
        http.MultipartFile.fromBytes(
          'image',
          multipart.bytes,
          filename: multipart.filename,
          contentType: http.MediaType.parse(multipart.mediaType),
        ),
      );
      message = upload;
    } else {
      message = http.AbortableRequest(method, uri, abortTrigger: abort.future);
    }
    message.headers['Accept'] = accept;
    if (request.requiresSession) {
      String? token;
      try {
        token = await readSessionToken?.call();
      } catch (_) {
        throw const BackendApiException(
          kind: BackendFailureKind.sessionUnavailable,
        );
      }
      if (token == null || !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(token)) {
        throw const BackendApiException(
          kind: BackendFailureKind.sessionUnavailable,
        );
      }
      message.headers['Authorization'] = 'Bearer $token';
    }
    if (request.reauthenticationGrant case final grant?) {
      if (!request.requiresSession ||
          !RegExp(r'^[a-f0-9]{64}$').hasMatch(grant)) {
        throw const BackendApiException(
          kind: BackendFailureKind.invalidRequest,
        );
      }
      message.headers['X-Reauthentication-Grant'] = grant;
    }
    if (request.contextVersion != null) {
      if (!RegExp(r'^[0-9]+$').hasMatch(request.contextVersion!)) {
        throw const BackendApiException(
          kind: BackendFailureKind.invalidRequest,
        );
      }
      message.headers['X-Environment-Context-Version'] =
          request.contextVersion!;
    }
    if (request.idempotencyKey != null) {
      if (!_safeHeaderValue(request.idempotencyKey!)) {
        throw const BackendApiException(
          kind: BackendFailureKind.invalidRequest,
        );
      }
      message.headers['Idempotency-Key'] = request.idempotencyKey!;
    }
    if (request.ifMatch != null) {
      final etag = request.ifMatch!;
      if (!_safeHeaderValue(etag) || !RegExp(r'^"[^"\\]+"$').hasMatch(etag)) {
        throw const BackendApiException(
          kind: BackendFailureKind.invalidRequest,
        );
      }
      message.headers['If-Match'] = etag;
    }
    if (request.jsonBody != null) {
      if (request.jsonBody is! Map<String, Object?>) {
        throw const BackendApiException(
          kind: BackendFailureKind.invalidRequest,
        );
      }
      message.headers['Content-Type'] = 'application/json; charset=utf-8';
      try {
        (message as http.Request).body = jsonEncode(request.jsonBody);
      } on JsonUnsupportedObjectError {
        throw const BackendApiException(
          kind: BackendFailureKind.invalidRequest,
        );
      }
    }

    var expired = false;
    final timer = Timer(config.requestTimeout, () {
      expired = true;
      if (!abort.isCompleted) abort.complete();
    });
    http.Response response;
    try {
      response = await (() async {
        final streamed = await httpClient.send(message);
        return http.Response.fromStream(streamed);
      })().timeout(config.requestTimeout);
    } on TimeoutException {
      if (!abort.isCompleted) abort.complete();
      throw BackendApiException(
        kind: BackendFailureKind.timeout,
        outcomeUnknown: method != 'GET',
      );
    } on http.RequestAbortedException {
      throw BackendApiException(
        kind: expired
            ? BackendFailureKind.timeout
            : BackendFailureKind.canceled,
        outcomeUnknown: method != 'GET',
      );
    } on http.ClientException {
      throw BackendApiException(
        kind: BackendFailureKind.network,
        outcomeUnknown: method != 'GET',
      );
    } finally {
      timer.cancel();
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _problem(response, response.headers['x-correlation-id']);
    }
    return response;
  }

  BackendResponse _decodeJson(http.Response response) {
    final correlationId = response.headers['x-correlation-id'];
    if (response.statusCode == 204) {
      if (response.bodyBytes.isNotEmpty) {
        throw BackendApiException(
          kind: BackendFailureKind.invalidResponse,
          status: 204,
          correlationId: correlationId,
        );
      }
      return BackendResponse(
        status: 204,
        data: null,
        etag: response.headers['etag'],
        correlationId: correlationId,
      );
    }
    if (!_isJson(response.headers['content-type'])) {
      throw BackendApiException(
        kind: BackendFailureKind.invalidResponse,
        status: response.statusCode,
        correlationId: correlationId,
      );
    }
    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map && data is! List) {
        throw BackendApiException(
          kind: BackendFailureKind.invalidResponse,
          status: response.statusCode,
          correlationId: correlationId,
        );
      }
      return BackendResponse(
        status: response.statusCode,
        data: data,
        etag: response.headers['etag'],
        location: response.headers['location'],
        correlationId: correlationId,
      );
    } on FormatException {
      throw BackendApiException(
        kind: BackendFailureKind.invalidResponse,
        status: response.statusCode,
        correlationId: correlationId,
      );
    }
  }

  static bool _safeHeaderValue(String value) =>
      value.isNotEmpty &&
      value.length <= 128 &&
      !RegExp(r'[\r\n\x00-\x1f\x7f]').hasMatch(value);

  static bool _isJson(String? contentType) =>
      contentType?.split(';').first.trim().toLowerCase() == 'application/json';

  static BackendApiException _problem(
    http.Response response,
    String? headerCorrelationId,
  ) {
    String? code;
    String? retry;
    var correlationId = headerCorrelationId;
    if (response.headers['content-type']
            ?.split(';')
            .first
            .trim()
            .toLowerCase() ==
        'application/problem+json') {
      try {
        final body = jsonDecode(utf8.decode(response.bodyBytes));
        if (body is! Map<String, dynamic> ||
            body['status'] != response.statusCode ||
            body['type'] is! String ||
            body['title'] is! String ||
            body['code'] is! String ||
            !RegExp(r'^[A-Z][A-Z0-9_]{1,63}$')
                .hasMatch(body['code'] as String) ||
            body['correlationId'] is! String ||
            !const {'none', 'later'}.contains(body['retry'])) {
          return BackendApiException(
            kind: BackendFailureKind.invalidResponse,
            status: response.statusCode,
            correlationId: headerCorrelationId,
          );
        }
        code = body['code'] as String;
        retry = body['retry'] as String;
        correlationId = body['correlationId'] as String;
      } on FormatException {
        return BackendApiException(
          kind: BackendFailureKind.invalidResponse,
          status: response.statusCode,
          correlationId: headerCorrelationId,
        );
      }
    }
    final kind = switch (response.statusCode) {
      400 || 422 => BackendFailureKind.invalidRequest,
      401 => BackendFailureKind.unauthenticated,
      403 => BackendFailureKind.forbidden,
      404 => BackendFailureKind.unavailableResource,
      410 => BackendFailureKind.gone,
      409 => BackendFailureKind.conflict,
      412 => BackendFailureKind.preconditionFailed,
      428 => BackendFailureKind.preconditionRequired,
      429 => BackendFailureKind.rateLimited,
      413 => BackendFailureKind.payloadTooLarge,
      503 => BackendFailureKind.serviceUnavailable,
      _ => BackendFailureKind.serverError,
    };
    return BackendApiException(
      kind: kind,
      status: response.statusCode,
      code: code,
      correlationId: correlationId,
      retry: retry,
    );
  }
}
