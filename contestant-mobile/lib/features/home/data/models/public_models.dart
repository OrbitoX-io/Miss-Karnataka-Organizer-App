import 'package:flutter/foundation.dart';

@immutable
class EditionFeeSummary {
  const EditionFeeSummary({
    required this.id,
    required this.versionNumber,
    required this.baseAmountPaise,
    required this.taxAmountPaise,
    required this.totalAmountPaise,
    required this.currency,
    required this.taxTreatment,
  });

  final String id;
  final int versionNumber;
  final int baseAmountPaise;
  final int taxAmountPaise;
  final int totalAmountPaise;
  final String currency;
  final String taxTreatment;

  bool get isFree => totalAmountPaise == 0;

  String get formattedTotal {
    if (isFree) return 'Free (₹0)';
    final rupees = totalAmountPaise / 100.0;
    return totalAmountPaise % 100 == 0
        ? '₹${rupees.toStringAsFixed(0)}'
        : '₹${rupees.toStringAsFixed(2)}';
  }

  factory EditionFeeSummary.fromJson(Map<String, dynamic> json) {
    return EditionFeeSummary(
      id: json['id']?.toString() ?? '',
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 1,
      baseAmountPaise: (json['baseAmountPaise'] as num?)?.toInt() ?? 0,
      taxAmountPaise: (json['taxAmountPaise'] as num?)?.toInt() ?? 0,
      totalAmountPaise: (json['totalAmountPaise'] as num?)?.toInt() ?? 0,
      currency: json['currency']?.toString() ?? 'INR',
      taxTreatment: json['taxTreatment']?.toString() ?? 'NO_GST',
    );
  }
}

@immutable
class EditionSummary {
  const EditionSummary({
    required this.id,
    required this.title,
    required this.editionLabel,
    required this.publicSlug,
    required this.state,
    required this.timezone,
    this.registrationOpensAt,
    this.registrationClosesAt,
    this.supportConfig,
    this.activeFee,
  });

  final String id;
  final String title;
  final String editionLabel;
  final String publicSlug;
  final String state;
  final String timezone;
  final DateTime? registrationOpensAt;
  final DateTime? registrationClosesAt;
  final Map<String, dynamic>? supportConfig;
  final EditionFeeSummary? activeFee;

  bool get isRegistrationOpen => state == 'REGISTRATION_OPEN';
  int? get activeFeeTotalPaise => activeFee?.totalAmountPaise;
  bool get isFreeEntry => activeFee?.isFree ?? false;
  String? get formattedFeeLabel => activeFee?.formattedTotal;

  factory EditionSummary.fromJson(Map<String, dynamic> json) {
    final feeRaw = json['activeFeeVersion'];
    return EditionSummary(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Miss Karnataka',
      editionLabel: json['editionLabel']?.toString() ?? '',
      publicSlug: json['publicSlug']?.toString() ?? '',
      state: json['state']?.toString() ?? 'SCHEDULED',
      timezone: json['timezone']?.toString() ?? 'Asia/Kolkata',
      registrationOpensAt: json['registrationOpensAt'] != null
          ? DateTime.tryParse(json['registrationOpensAt'].toString())
          : null,
      registrationClosesAt: json['registrationClosesAt'] != null
          ? DateTime.tryParse(json['registrationClosesAt'].toString())
          : null,
      supportConfig: json['supportConfigJson'] is Map<String, dynamic>
          ? json['supportConfigJson'] as Map<String, dynamic>
          : null,
      activeFee: feeRaw is Map<String, dynamic>
          ? EditionFeeSummary.fromJson(feeRaw)
          : null,
    );
  }
}

@immutable
class AppBootstrapData {
  const AppBootstrapData({
    this.activeEdition,
    this.maintenanceMode = false,
    this.maintenanceMessage,
  });

  final EditionSummary? activeEdition;
  final bool maintenanceMode;
  final String? maintenanceMessage;

  factory AppBootstrapData.fromJson(Map<String, dynamic> json) {
    final activeRaw = json['activeEdition'];
    final configs = json['clientConfigs'] is List
        ? json['clientConfigs'] as List
        : const <dynamic>[];
    var maintenanceMode = false;
    String? maintenanceMessage;
    for (final cfg in configs) {
      if (cfg is Map<String, dynamic> && cfg['maintenanceMode'] == true) {
        maintenanceMode = true;
        maintenanceMessage = cfg['maintenanceMessage']?.toString();
        break;
      }
    }
    return AppBootstrapData(
      activeEdition: activeRaw is Map<String, dynamic>
          ? EditionSummary.fromJson(activeRaw)
          : null,
      maintenanceMode: maintenanceMode,
      maintenanceMessage: maintenanceMessage,
    );
  }
}

@immutable
class DistrictItem {
  const DistrictItem({
    required this.id,
    required this.code,
    required this.name,
    required this.isKarnataka,
  });

  final String id;
  final String code;
  final String name;
  final bool isKarnataka;

  factory DistrictItem.fromJson(Map<String, dynamic> json) {
    return DistrictItem(
      id: json['id']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      isKarnataka: json['isKarnataka'] == true,
    );
  }
}

@immutable
class SponsorItem {
  const SponsorItem({
    required this.id,
    required this.brandName,
    this.tierName,
    this.logoAssetId,
    this.description,
    this.websiteUrl,
    this.instagramUrl,
  });

  final String id;
  final String brandName;
  final String? tierName;
  final String? logoAssetId;
  final String? description;
  final String? websiteUrl;
  final String? instagramUrl;

  factory SponsorItem.fromJson(Map<String, dynamic> json) {
    final tier = json['tier'] is Map<String, dynamic>
        ? json['tier'] as Map<String, dynamic>
        : null;
    return SponsorItem(
      id: json['id']?.toString() ?? '',
      brandName: json['brandName']?.toString() ?? '',
      tierName: tier?['name']?.toString(),
      logoAssetId: json['logoAssetId']?.toString(),
      description: json['description']?.toString(),
      websiteUrl: json['websiteUrl']?.toString(),
      instagramUrl: json['instagramUrl']?.toString(),
    );
  }
}

@immutable
class ScheduleItem {
  const ScheduleItem({
    required this.id,
    required this.eventId,
    required this.title,
    this.description,
    required this.scheduleType,
    required this.startsAt,
    required this.endsAt,
    this.venueDetails,
    this.bannerAssetId,
  });

  final String id;
  final String eventId;
  final String title;
  final String? description;
  final String scheduleType;
  final DateTime startsAt;
  final DateTime endsAt;
  final String? venueDetails;
  final String? bannerAssetId;

  factory ScheduleItem.fromJson(Map<String, dynamic> json) {
    return ScheduleItem(
      id: json['id']?.toString() ?? '',
      eventId: json['eventId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      scheduleType: json['scheduleType']?.toString() ?? 'EVENT',
      startsAt: DateTime.tryParse(json['startsAt']?.toString() ?? '') ??
          DateTime.now(),
      endsAt:
          DateTime.tryParse(json['endsAt']?.toString() ?? '') ?? DateTime.now(),
      venueDetails: json['venueDetails']?.toString(),
      bannerAssetId: json['bannerAssetId']?.toString(),
    );
  }
}

@immutable
class PublicContentItem {
  const PublicContentItem({
    required this.id,
    required this.slug,
    required this.contentType,
    required this.title,
    required this.bodyText,
    this.updatedAt,
  });

  final String id;
  final String slug;
  final String contentType;
  final String title;
  final String bodyText;
  final DateTime? updatedAt;

  factory PublicContentItem.fromJson(Map<String, dynamic> json) {
    final bodyJson = json['bodyJson'];
    var text = '';
    if (bodyJson is String) {
      text = bodyJson;
    } else if (bodyJson is Map<String, dynamic>) {
      text = bodyJson['summary']?.toString() ??
          bodyJson['body']?.toString() ??
          bodyJson['answer']?.toString() ??
          bodyJson['text']?.toString() ??
          bodyJson.values.whereType<String>().join('\n');
    }
    return PublicContentItem(
      id: json['id']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      contentType: json['contentType']?.toString() ?? 'ANNOUNCEMENT',
      title: json['title']?.toString() ?? '',
      bodyText: text,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }
}

@immutable
class WinnerItem {
  const WinnerItem({
    required this.id,
    required this.title,
    required this.fullName,
    required this.placement,
    this.photoAssetId,
    this.bio,
  });

  final String id;
  final String title;
  final String fullName;
  final int placement;
  final String? photoAssetId;
  final String? bio;

  factory WinnerItem.fromJson(Map<String, dynamic> json) {
    return WinnerItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      placement: (json['placement'] as num?)?.toInt() ?? 1,
      photoAssetId: json['photoAssetId']?.toString(),
      bio: json['bio']?.toString(),
    );
  }
}

@immutable
class LiveBroadcast {
  const LiveBroadcast({
    required this.id,
    required this.eventId,
    required this.title,
    required this.youtubeVideoId,
    required this.state,
    this.plannedStartAt,
    this.updatedAt,
  });

  final String id;
  final String eventId;
  final String title;
  final String youtubeVideoId;
  final String state; // DRAFT | SCHEDULED | LIVE | ENDED | REPLAY_AVAILABLE
  final DateTime? plannedStartAt;
  final DateTime? updatedAt;

  bool get isLive => state == 'LIVE';
  bool get hasReplay => state == 'REPLAY_AVAILABLE';

  factory LiveBroadcast.fromJson(Map<String, dynamic> json) {
    return LiveBroadcast(
      id: json['id']?.toString() ?? '',
      eventId: json['eventId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      youtubeVideoId: json['youtubeVideoId']?.toString() ?? '',
      state: json['state']?.toString() ?? 'SCHEDULED',
      plannedStartAt: json['plannedStartAt'] != null
          ? DateTime.tryParse(json['plannedStartAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }
}

@immutable
class StageVideoChapterItem {
  const StageVideoChapterItem({
    required this.title,
    required this.startSeconds,
    required this.endSeconds,
  });

  final String title;
  final int startSeconds;
  final int endSeconds;

  factory StageVideoChapterItem.fromJson(Map<String, dynamic> json) {
    final start = (json['startSeconds'] as num?)?.toInt() ?? 0;
    final rawEnd = (json['endSeconds'] as num?)?.toInt() ?? (start + 30);
    return StageVideoChapterItem(
      title: json['title']?.toString() ?? '',
      startSeconds: start < 0 ? 0 : start,
      endSeconds: rawEnd > start ? rawEnd : (start + 30),
    );
  }
}

@immutable
class StageVideoItem {
  const StageVideoItem({
    required this.id,
    required this.youtubeVideoId,
    required this.title,
    required this.category,
    required this.instructor,
    required this.durationLabel,
    required this.totalSeconds,
    required this.viewsLabel,
    required this.description,
    this.thumbnailUrl,
    this.isFeatured = false,
    this.isLiveStream = false,
    this.tags = const [],
    this.chapters = const [],
  });

  final String id;
  final String youtubeVideoId;
  final String title;
  final String category;
  final String instructor;
  final String durationLabel;
  final int totalSeconds;
  final String viewsLabel;
  final String description;
  final String? thumbnailUrl;
  final bool isFeatured;
  final bool isLiveStream;
  final List<String> tags;
  final List<StageVideoChapterItem> chapters;

  factory StageVideoItem.fromJson(Map<String, dynamic> json) {
    final rawChapters = json['chapters'] is List ? json['chapters'] as List : const [];
    final rawTags = json['tags'] is List ? json['tags'] as List : const [];
    return StageVideoItem(
      id: json['id']?.toString() ?? '',
      youtubeVideoId: json['youtubeVideoId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Runway & Poise',
      instructor: json['instructor']?.toString() ?? 'Miss Karnataka Academy',
      durationLabel: json['durationLabel']?.toString() ?? '10:00',
      totalSeconds: (json['totalSeconds'] as num?)?.toInt() ?? 600,
      viewsLabel: json['viewsLabel']?.toString() ?? 'Stage Academy',
      description: json['description']?.toString() ?? '',
      thumbnailUrl:
          (json['thumbnailUrl'] ?? json['thumbnail_url'])?.toString().trim(),
      isFeatured: json['isFeatured'] == true,
      isLiveStream: json['isLiveStream'] == true,
      tags: rawTags.map((e) => e.toString()).where((e) => e.isNotEmpty).toList(),
      chapters: rawChapters
          .whereType<Map<String, dynamic>>()
          .map(StageVideoChapterItem.fromJson)
          .where((c) => c.title.isNotEmpty)
          .toList(),
    );
  }
}

@immutable
class EventHomeData {
  const EventHomeData({
    required this.event,
    required this.sponsors,
    required this.upcomingSchedules,
    required this.announcements,
    this.broadcast,
    this.videos = const [],
  });

  final EditionSummary event;
  final List<SponsorItem> sponsors;
  final List<ScheduleItem> upcomingSchedules;
  final List<PublicContentItem> announcements;
  final LiveBroadcast? broadcast;
  final List<StageVideoItem> videos;

  factory EventHomeData.fromJson(Map<String, dynamic> json) {
    final eventRaw = json['event'] as Map<String, dynamic>;
    final sponsorsRaw =
        json['sponsors'] is List ? json['sponsors'] as List : const [];
    final schedulesRaw = json['upcomingSchedules'] is List
        ? json['upcomingSchedules'] as List
        : const [];
    final announcementsRaw = json['announcements'] is List
        ? json['announcements'] as List
        : const [];
    final videosRaw = json['videos'] is List ? json['videos'] as List : const [];
    final broadcastRaw = json['broadcast'];

    return EventHomeData(
      event: EditionSummary.fromJson(eventRaw),
      sponsors: sponsorsRaw
          .whereType<Map<String, dynamic>>()
          .map(SponsorItem.fromJson)
          .toList(),
      upcomingSchedules: schedulesRaw
          .whereType<Map<String, dynamic>>()
          .map(ScheduleItem.fromJson)
          .toList(),
      announcements: announcementsRaw
          .whereType<Map<String, dynamic>>()
          .map(PublicContentItem.fromJson)
          .toList(),
      broadcast: broadcastRaw is Map<String, dynamic>
          ? LiveBroadcast.fromJson(broadcastRaw)
          : null,
      videos: videosRaw
          .whereType<Map<String, dynamic>>()
          .map(StageVideoItem.fromJson)
          .where((v) => v.youtubeVideoId.isNotEmpty)
          .toList(),
    );
  }
}
