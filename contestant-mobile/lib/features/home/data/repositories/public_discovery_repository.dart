import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../models/public_models.dart';

abstract class PublicDiscoveryRepository {
  Future<AppBootstrapData> getBootstrap();
  Future<List<DistrictItem>> listDistricts();
  Future<List<EditionSummary>> listPublishedEvents();
  Future<EditionSummary> getEvent(String eventId);
  Future<EventHomeData> getEventHome(String eventId);
  Future<List<SponsorItem>> listSponsors(String eventId);
  Future<List<ScheduleItem>> listSchedules(String eventId);
  Future<ScheduleItem> getScheduleDetail(String eventId, String scheduleId);
  Future<List<PublicContentItem>> listFaqs();
  Future<List<WinnerItem>> listWinners(String eventId);
  Future<LiveBroadcast?> getBroadcast(String eventId);
  Future<List<StageVideoItem>> listVideos(String eventId);
  Future<void> submitPartnerInquiry({
    String? eventId,
    required String organizationName,
    required String contactPerson,
    required String email,
    required String phone,
    String? desiredTier,
    required String message,
  });
  String publicMediaUrl(String publicAssetId);
}

class ApiPublicDiscoveryRepository implements PublicDiscoveryRepository {
  ApiPublicDiscoveryRepository(this._client);

  final ApiClient _client;

  @override
  String publicMediaUrl(String publicAssetId) =>
      _client.buildPublicMediaUrl(publicAssetId);

  @override
  Future<AppBootstrapData> getBootstrap() {
    return _client.get(
      '/app/bootstrap',
      requiresAuth: false,
      parser: (json) => AppBootstrapData.fromJson(
        json as Map<String, dynamic>,
      ),
    );
  }

  @override
  Future<List<DistrictItem>> listDistricts() {
    return _client.get(
      '/reference/karnataka-districts',
      requiresAuth: false,
      parser: (json) => (json as List)
          .whereType<Map<String, dynamic>>()
          .map(DistrictItem.fromJson)
          .toList(),
    );
  }

  @override
  Future<List<EditionSummary>> listPublishedEvents() {
    return _client.get(
      '/public/events',
      requiresAuth: false,
      parser: (json) => (json as List)
          .whereType<Map<String, dynamic>>()
          .map(EditionSummary.fromJson)
          .toList(),
    );
  }

  @override
  Future<EditionSummary> getEvent(String eventId) {
    return _client.get(
      '/public/events/$eventId',
      requiresAuth: false,
      parser: (json) => EditionSummary.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<EventHomeData> getEventHome(String eventId) {
    return _client.get(
      '/public/events/$eventId/home',
      requiresAuth: false,
      parser: (json) => EventHomeData.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<List<SponsorItem>> listSponsors(String eventId) {
    return _client.get(
      '/public/events/$eventId/sponsors',
      requiresAuth: false,
      parser: (json) => (json as List)
          .whereType<Map<String, dynamic>>()
          .map(SponsorItem.fromJson)
          .toList(),
    );
  }

  @override
  Future<List<ScheduleItem>> listSchedules(String eventId) {
    return _client.get(
      '/public/events/$eventId/schedules',
      requiresAuth: false,
      parser: (json) => (json as List)
          .whereType<Map<String, dynamic>>()
          .map(ScheduleItem.fromJson)
          .toList(),
    );
  }

  @override
  Future<ScheduleItem> getScheduleDetail(String eventId, String scheduleId) {
    return _client.get(
      '/public/events/$eventId/schedules/$scheduleId',
      requiresAuth: false,
      parser: (json) => ScheduleItem.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<List<PublicContentItem>> listFaqs() {
    return _client.get(
      '/public/faqs',
      requiresAuth: false,
      parser: (json) => (json as List)
          .whereType<Map<String, dynamic>>()
          .map(PublicContentItem.fromJson)
          .toList(),
    );
  }

  @override
  Future<List<WinnerItem>> listWinners(String eventId) {
    return _client.get(
      '/public/events/$eventId/winners',
      requiresAuth: false,
      parser: (json) => (json as List)
          .whereType<Map<String, dynamic>>()
          .map(WinnerItem.fromJson)
          .toList(),
    );
  }

  @override
  Future<LiveBroadcast?> getBroadcast(String eventId) {
    return _client.get(
      '/public/events/$eventId/broadcast',
      requiresAuth: false,
      parser: (json) =>
          json is Map<String, dynamic> ? LiveBroadcast.fromJson(json) : null,
    );
  }

  @override
  Future<List<StageVideoItem>> listVideos(String eventId) {
    return _client.get(
      '/public/events/$eventId/videos',
      requiresAuth: false,
      parser: (json) => (json as List)
          .whereType<Map<String, dynamic>>()
          .map(StageVideoItem.fromJson)
          .where((v) => v.youtubeVideoId.isNotEmpty)
          .toList(),
    );
  }

  @override
  Future<void> submitPartnerInquiry({
    String? eventId,
    required String organizationName,
    required String contactPerson,
    required String email,
    required String phone,
    String? desiredTier,
    required String message,
  }) {
    return _client.post<void>(
      '/public/partner-inquiries',
      requiresAuth: false,
      data: {
        if (eventId != null) 'eventId': eventId,
        'organizationName': organizationName,
        'contactPerson': contactPerson,
        'email': email,
        'phone': phone,
        if (desiredTier != null && desiredTier.isNotEmpty)
          'desiredTier': desiredTier,
        'message': message,
        'consentVersion': 'v1.0',
      },
      parser: (_) {},
    );
  }
}

final publicDiscoveryRepositoryProvider =
    Provider<PublicDiscoveryRepository>((ref) {
  return ApiPublicDiscoveryRepository(ref.watch(apiClientProvider));
});
