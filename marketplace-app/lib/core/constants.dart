/// App-wide constants — centralised so only one file changes when
/// the backend URL changes (e.g. staging vs. production).
class AppConstants {
  AppConstants._();

  // ── Backend ───────────────────────────────────────────────────────────
  /// Change to your machine's IP when running on a physical device.
  /// Use 10.0.2.2 for Android emulator (maps to host machine localhost).
  static const String baseUrl = 'http://localhost:8080';
  static const String wsUrl   = 'http://localhost:8080/ws';

  // ── API paths ─────────────────────────────────────────────────────────
  static const String loginPath     = '/api/auth/login';
  static const String registerPath  = '/api/auth/register';
  static const String jobsPath      = '/api/jobs';
  static const String myJobsPath    = '/api/jobs/my';
  static const String workersPath   = '/api/workers';

  // ── STOMP destinations ────────────────────────────────────────────────
  /// Worker subscribes to /topic/jobs/{profession} to receive live broadcasts.
  static String jobBroadcastTopic(String profession) =>
      '/topic/jobs/${profession.toLowerCase()}';

  /// Client subscribes to /user/queue/jobs/{jobId}/bids for incoming bids.
  static String clientBidQueue(String jobId) =>
      '/user/queue/jobs/$jobId/bids';

  /// Worker subscribes to /user/queue/wallet for lead fee notifications.
  static const String workerWalletQueue = '/user/queue/wallet';

  /// Worker subscribes to /user/queue/notifications.
  static const String notificationsQueue = '/user/queue/notifications';

  /// REST bid placement (used when WebSocket is unreliable).
  static String placeBidPath(String jobId) => '/api/jobs/$jobId/bids';
  static String acceptBidPath(String jobId, String bidId) =>
      '/api/jobs/$jobId/bids/$bidId/accept';
  static String cancelJobPath(String jobId) => '/api/jobs/$jobId/cancel';

  // ── Storage keys ──────────────────────────────────────────────────────
  static const String tokenKey  = 'access_token';
  static const String userIdKey = 'user_id';
  static const String roleKey   = 'user_role';
  static const String nameKey   = 'user_name';
  static const String emailKey  = 'user_email';
}
