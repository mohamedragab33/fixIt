import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';
import '../../../core/constants.dart';
import '../../../core/di/providers.dart';
import '../../../core/network/api_client.dart';
import '../data/job_repository.dart';
import '../domain/job_model.dart';

// ── State ─────────────────────────────────────────────────────────────────

class JobState {
  const JobState({
    this.myJobs    = const [],
    this.liveJobs  = const [],
    this.isLoading = false,
    this.error,
  });

  final List<JobModel> myJobs;
  final List<JobModel> liveJobs;  // Worker real-time feed
  final bool           isLoading;
  final String?        error;

  JobState copyWith({
    List<JobModel>? myJobs,
    List<JobModel>? liveJobs,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) =>
      JobState(
        myJobs:    myJobs    ?? this.myJobs,
        liveJobs:  liveJobs  ?? this.liveJobs,
        isLoading: isLoading ?? this.isLoading,
        error:     clearError ? null : (error ?? this.error),
      );
}

// ── Notifier ──────────────────────────────────────────────────────────────

class JobNotifier extends StateNotifier<JobState> {
  JobNotifier(this._repo) : super(const JobState());

  final JobRepository _repo;
  StompClient?        _stomp;

  // ───────── Client: My Jobs ──────────────────────────────────────────

  Future<void> loadMyJobs() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final jobs = await _repo.getMyJobs();
      state = state.copyWith(myJobs: jobs, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: dioErrorMessage(e));
    }
  }

  // ───────── Client: Create Job ────────────────────────────────────────

  Future<JobModel?> createJob({
    required String category,
    required String description,
    required double longitude,
    required double latitude,
    required String addressLabel,
    required double proposedPrice,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final job = await _repo.createJob(
        category: category,
        description: description,
        longitude: longitude,
        latitude: latitude,
        addressLabel: addressLabel,
        proposedPrice: proposedPrice,
      );
      state = state.copyWith(
        myJobs: [job, ...state.myJobs],
        isLoading: false,
      );
      return job;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: dioErrorMessage(e));
      return null;
    }
  }

  // ───────── Client: Cancel Job ────────────────────────────────────────

  Future<bool> cancelJob(String jobId) async {
    try {
      await _repo.cancelJob(jobId);
      await loadMyJobs();
      return true;
    } catch (e) {
      state = state.copyWith(error: dioErrorMessage(e));
      return false;
    }
  }

  // ───────── Client: Accept Bid ────────────────────────────────────────

  Future<bool> acceptBid(String jobId, String bidId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.acceptBid(jobId, bidId);
      await loadMyJobs();   // Refresh job list to reflect IN_PROGRESS
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: dioErrorMessage(e));
      return false;
    }
  }

  // ───────── Worker: Place Bid ─────────────────────────────────────────

  Future<bool> placeBid({
    required String jobId,
    required double amount,
    String? message,
  }) async {
    state = state.copyWith(clearError: true);
    try {
      await _repo.placeBid(jobId: jobId, amount: amount, message: message);
      return true;
    } catch (e) {
      state = state.copyWith(error: dioErrorMessage(e));
      return false;
    }
  }

  Future<void> loadWorkerJobs(String category) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final jobs = await _repo.getOpenJobsByCategory(category);
      state = state.copyWith(liveJobs: jobs, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: dioErrorMessage(e));
    }
  }

  // ───────── Worker: WebSocket real-time feed ───────────────────────────

  /// Connects to the STOMP broker using SockJS and subscribes to the
  /// /topic/jobs/{profession} broadcast channel.
  ///
  /// Whenever the backend broadcasts a new job, it is prepended to
  /// [liveJobs] in real-time so the worker's job feed updates instantly.
  void connectWorkerSocket({
    required String profession,
    required String token,
  }) {
    _stomp = StompClient(
      config: StompConfig.sockJS(
        url: AppConstants.wsUrl,
        onConnect: (frame) {
          _stomp!.subscribe(
            destination: AppConstants.jobBroadcastTopic(profession),
            callback: (frame) {
              if (frame.body == null) return;
              try {
                final decoded = jsonDecode(frame.body!) as Map<String, dynamic>;
                final job = JobModel.fromJson(decoded);
                // Prepend so newest appears at the top
                state = state.copyWith(liveJobs: [job, ...state.liveJobs]);
              } catch (_) {
                // Ignore malformed WebSocket frames
              }
            },
          );
        },
        stompConnectHeaders: {'Authorization': 'Bearer $token'},
        webSocketConnectHeaders: {'Authorization': 'Bearer $token'},
        onWebSocketError: (_) {},   // Silent reconnect handled by stomp_dart_client
        onDisconnect: (_) {},
      ),
    );
    _stomp!.activate();
  }

  void disconnectSocket() {
    _stomp?.deactivate();
    _stomp = null;
  }

  @override
  void dispose() {
    disconnectSocket();
    super.dispose();
  }
}

// ── Provider ─────────────────────────────────────────────────────────────

final jobNotifierProvider =
    StateNotifierProvider<JobNotifier, JobState>((ref) {
  return JobNotifier(ref.read(jobRepositoryProvider));
});
