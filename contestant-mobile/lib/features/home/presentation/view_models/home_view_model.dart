import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/api_error.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/state/async_state.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../data/models/public_models.dart';
import '../../data/repositories/public_discovery_repository.dart';

@immutable
class HomeDashboardData {
  const HomeDashboardData({
    required this.bootstrap,
    required this.editions,
    required this.selectedEdition,
    required this.homeFeed,
    required this.winners,
    required this.faqs,
    required this.districts,
  });

  final AppBootstrapData bootstrap;
  final List<EditionSummary> editions;
  final EditionSummary selectedEdition;
  final EventHomeData homeFeed;
  final List<WinnerItem> winners;
  final List<PublicContentItem> faqs;
  final List<DistrictItem> districts;
}

class HomeViewModel extends StateNotifier<ViewState<HomeDashboardData>> {
  HomeViewModel({
    required PublicDiscoveryRepository repository,
    required SecureStorageService storage,
  })  : _repo = repository,
        _storage = storage,
        super(const InitialState());

  final PublicDiscoveryRepository _repo;
  final SecureStorageService _storage;
  int _editionSwitchEpoch = 0;

  Future<void> load({String? preferredEventId}) async {
    final prev = state.dataOrNull;
    if (prev == null) {
      state = const LoadingState(message: 'Loading Miss Karnataka editions...');
    }

    try {
      final results = await Future.wait([
        _repo.getBootstrap(),
        _repo.listPublishedEvents(),
        _repo.listDistricts(),
        _repo.listFaqs(),
      ]);

      final bootstrap = results[0] as AppBootstrapData;
      final editions = results[1] as List<EditionSummary>;
      final districts = results[2] as List<DistrictItem>;
      final faqs = results[3] as List<PublicContentItem>;

      if (bootstrap.maintenanceMode) {
        state = EmptyState(
          title: 'Scheduled Maintenance',
          message: bootstrap.maintenanceMessage ??
              'Miss Karnataka services are undergoing brief maintenance.',
        );
        return;
      }

      final storedEventId =
          preferredEventId ?? await _storage.readSelectedEventId();

      EditionSummary? selected;
      if (storedEventId != null) {
        for (final e in editions) {
          if (e.id == storedEventId) {
            selected = e;
            break;
          }
        }
      }
      selected ??= bootstrap.activeEdition ??
          (editions.isNotEmpty ? editions.first : null);

      if (selected == null) {
        state = const EmptyState(
          title: 'No Active Editions Yet',
          message:
              'Official Miss Karnataka editions will appear here once published by the organizers.',
        );
        return;
      }

      await _storage.saveSelectedEventId(selected.id);

      final homeFuture = _repo.getEventHome(selected.id);
      final winnersFuture = _repo.listWinners(selected.id);
      final homeFeed = await homeFuture;
      final winners = await winnersFuture;

      state = LoadedState(
        HomeDashboardData(
          bootstrap: bootstrap,
          editions: editions,
          selectedEdition: homeFeed.event,
          homeFeed: homeFeed,
          winners: winners,
          faqs: faqs,
          districts: districts,
        ),
      );
    } catch (err) {
      final apiError = ErrorMapper.fromObject(err);
      state = RecoverableErrorState(apiError, previousData: prev);
    }
  }

  Future<void> selectEdition(String eventId) async {
    final epoch = ++_editionSwitchEpoch;
    final current = state.dataOrNull;
    if (current == null) {
      await _storage.saveSelectedEventId(eventId);
      await load(preferredEventId: eventId);
      return;
    }

    EditionSummary? target;
    for (final edition in current.editions) {
      if (edition.id == eventId) {
        target = edition;
        break;
      }
    }

    if (target == null) {
      await _storage.saveSelectedEventId(eventId);
      await load(preferredEventId: eventId);
      return;
    }

    // Optimistically reflect the chosen edition immediately while persisting
    // selection and fetching only the edition-specific feed & winners.
    state = LoadedState(
      HomeDashboardData(
        bootstrap: current.bootstrap,
        editions: current.editions,
        selectedEdition: target,
        homeFeed: EventHomeData(
          event: target,
          sponsors: current.homeFeed.sponsors,
          upcomingSchedules: current.homeFeed.upcomingSchedules,
          announcements: current.homeFeed.announcements,
          broadcast: current.homeFeed.broadcast,
          videos: current.homeFeed.videos,
        ),
        winners: current.winners,
        faqs: current.faqs,
        districts: current.districts,
      ),
    );

    try {
      final results = await Future.wait([
        _repo.getEventHome(eventId),
        _repo.listWinners(eventId),
        _storage.saveSelectedEventId(eventId),
      ]);
      if (!mounted || epoch != _editionSwitchEpoch) return;

      final homeFeed = results[0] as EventHomeData;
      final winners = results[1] as List<WinnerItem>;
      final latest = state.dataOrNull ?? current;

      state = LoadedState(
        HomeDashboardData(
          bootstrap: latest.bootstrap,
          editions: latest.editions,
          selectedEdition: homeFeed.event,
          homeFeed: homeFeed,
          winners: winners,
          faqs: latest.faqs,
          districts: latest.districts,
        ),
      );
    } catch (err) {
      if (!mounted || epoch != _editionSwitchEpoch) return;
      final apiError = ErrorMapper.fromObject(err);
      state = RecoverableErrorState(apiError, previousData: current);
    }
  }

  /// Refreshes Stage Academy videos & broadcast live from the backend APIs.
  Future<void> refreshVideos({bool silent = false}) async {
    final current = state.dataOrNull;
    if (current == null) {
      if (!silent) {
        await load();
      }
      return;
    }

    try {
      List<StageVideoItem> videos;
      try {
        videos = await _repo.listVideos(current.selectedEdition.id);
      } catch (err) {
        final mapped = ErrorMapper.fromObject(err);
        if (mapped.code == ApiErrorCode.notFound) {
          videos = current.homeFeed.videos;
        } else {
          rethrow;
        }
      }
      final broadcast = await _repo.getBroadcast(current.selectedEdition.id);
      if (!mounted) return;

      state = LoadedState(
        HomeDashboardData(
          bootstrap: current.bootstrap,
          editions: current.editions,
          selectedEdition: current.selectedEdition,
          homeFeed: EventHomeData(
            event: current.homeFeed.event,
            sponsors: current.homeFeed.sponsors,
            upcomingSchedules: current.homeFeed.upcomingSchedules,
            announcements: current.homeFeed.announcements,
            broadcast: broadcast,
            videos: videos,
          ),
          winners: current.winners,
          faqs: current.faqs,
          districts: current.districts,
        ),
      );
    } catch (err) {
      if (!mounted) return;
      if (silent) return;
      final apiError = ErrorMapper.fromObject(err);
      state = RecoverableErrorState(apiError, previousData: current);
    }
  }
}

final homeViewModelProvider =
    StateNotifierProvider<HomeViewModel, ViewState<HomeDashboardData>>((ref) {
  return HomeViewModel(
    repository: ref.watch(publicDiscoveryRepositoryProvider),
    storage: ref.watch(secureStorageProvider),
  );
});

final selectedEditionIdProvider = Provider<String?>((ref) {
  final homeState = ref.watch(homeViewModelProvider);
  return homeState.dataOrNull?.selectedEdition.id;
});
