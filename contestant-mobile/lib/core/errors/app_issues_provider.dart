import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'api_error.dart';

enum AppIssueSeverity { warning, error, fatal }

@immutable
class AppIssueEntry {
  const AppIssueEntry({
    required this.id,
    required this.timestamp,
    required this.title,
    required this.message,
    required this.code,
    this.severity = AppIssueSeverity.error,
    this.statusCode,
    this.requestId,
    this.source,
    this.hint,
  });

  final String id;
  final DateTime timestamp;
  final String title;
  final String message;
  final ApiErrorCode code;
  final AppIssueSeverity severity;
  final int? statusCode;
  final String? requestId;
  final String? source;
  final String? hint;

  String toSummaryText() {
    final buf = StringBuffer()
      ..writeln('[$title]')
      ..writeln('Time: ${timestamp.toIso8601String()}')
      ..writeln('Code: ${code.wireValue}${statusCode != null ? ' (HTTP $statusCode)' : ''}')
      ..writeln('Message: $message');
    if (source != null && source!.isNotEmpty) {
      buf.writeln('Source: $source');
    }
    if (requestId != null && requestId!.isNotEmpty) {
      buf.writeln('Reference: $requestId');
    }
    if (hint != null && hint!.isNotEmpty) {
      buf.writeln('Guidance: $hint');
    }
    return buf.toString().trim();
  }
}

/// Provides human-friendly troubleshooting guidance for a given [ApiErrorCode].
String? issueResolutionHint(ApiErrorCode code, {String? message}) {
  final lower = (message ?? '').toLowerCase();
  if (code == ApiErrorCode.appCheckFailed || lower.contains('app check')) {
    return 'Enable Firebase App Check API (firebaseappcheck.googleapis.com) in Google Cloud Console, allow it under API key restrictions, and register your debug token in Firebase Console.';
  }
  return switch (code) {
    ApiErrorCode.networkUnavailable =>
      'Check your internet connection or VPN and tap Check Live Server to verify API reachability.',
    ApiErrorCode.timeout =>
      'The server took too long to respond. Retry once your connection stabilizes.',
    ApiErrorCode.unauthenticated =>
      'Your session has expired or is missing. Sign in again to refresh your token.',
    ApiErrorCode.serviceUnavailable =>
      'The backend service is temporarily unavailable or under maintenance. Please retry shortly.',
    ApiErrorCode.resourceExhausted =>
      'Too many requests were sent in a short time. Wait a few seconds and retry.',
    _ => null,
  };
}

class AppIssuesNotifier extends StateNotifier<List<AppIssueEntry>> {
  AppIssuesNotifier() : super(const []);

  static const int _maxEntries = 40;
  int _seq = 0;

  void recordApiError(
    ApiError error, {
    String title = 'API Request Failed',
    String? source,
    AppIssueSeverity? severity,
  }) {
    record(
      AppIssueEntry(
        id: 'iss_${DateTime.now().microsecondsSinceEpoch}_${++_seq}',
        timestamp: DateTime.now(),
        title: title,
        message: error.message,
        code: error.code,
        severity: severity ??
            (error.isRecoverable
                ? AppIssueSeverity.error
                : AppIssueSeverity.fatal),
        statusCode: error.statusCode,
        requestId: error.requestId,
        source: source,
        hint: issueResolutionHint(error.code, message: error.message),
      ),
    );
  }

  void record(AppIssueEntry entry) {
    // Coalesce identical consecutive issues within 3 seconds to keep log clean.
    if (state.isNotEmpty) {
      final top = state.first;
      if (top.code == entry.code &&
          top.source == entry.source &&
          top.message == entry.message &&
          entry.timestamp.difference(top.timestamp).abs() <
              const Duration(seconds: 3)) {
        state = [entry, ...state.skip(1)];
        return;
      }
    }
    state = [entry, ...state].take(_maxEntries).toList(growable: false);
  }

  void clear() {
    state = const [];
  }
}

final appIssuesProvider =
    StateNotifierProvider<AppIssuesNotifier, List<AppIssueEntry>>((ref) {
  return AppIssuesNotifier();
});
