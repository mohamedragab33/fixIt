import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../storage/token_storage.dart';
import '../network/api_client.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/jobs/data/job_repository.dart';
import '../../features/worker/data/worker_repository.dart';

// ── Low-level singletons ─────────────────────────────────────────────────

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => TokenStorage(),
);

final dioProvider = Provider<Dio>(
  (ref) => createDio(ref.read(tokenStorageProvider)),
);

// ── Repositories ─────────────────────────────────────────────────────────

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.read(dioProvider), ref.read(tokenStorageProvider)),
);

final jobRepositoryProvider = Provider<JobRepository>(
  (ref) => JobRepository(ref.read(dioProvider)),
);

final workerRepositoryProvider = Provider<WorkerRepository>(
  (ref) => WorkerRepository(ref.read(dioProvider)),
);
