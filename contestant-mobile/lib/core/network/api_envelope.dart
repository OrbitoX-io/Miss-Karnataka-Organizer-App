import 'package:flutter/foundation.dart';

@immutable
class ResponseMeta {
  const ResponseMeta({
    required this.requestId,
    required this.servedAt,
  });

  final String requestId;
  final DateTime? servedAt;

  factory ResponseMeta.fromJson(Map<String, dynamic> json) {
    return ResponseMeta(
      requestId: json['requestId']?.toString() ?? '',
      servedAt: json['servedAt'] != null
          ? DateTime.tryParse(json['servedAt'].toString())
          : null,
    );
  }
}

/// Canonical `{ data, meta }` envelope returned by all `/api/v1` endpoints.
@immutable
class ApiEnvelope<T> {
  const ApiEnvelope({
    required this.data,
    required this.meta,
  });

  final T data;
  final ResponseMeta meta;

  static ApiEnvelope<T> parse<T>(
    dynamic raw,
    T Function(dynamic json) parser,
  ) {
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('Expected JSON object envelope.');
    }
    final metaJson = raw['meta'] is Map<String, dynamic>
        ? raw['meta'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return ApiEnvelope<T>(
      data: parser(raw['data']),
      meta: ResponseMeta.fromJson(metaJson),
    );
  }
}
