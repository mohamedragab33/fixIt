import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../app/theme.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../jobs/domain/job_model.dart';
import '../../jobs/presentation/job_notifier.dart';
import '../../../../core/di/providers.dart';

class WorkerHomeScreen extends ConsumerStatefulWidget {
  const WorkerHomeScreen({super.key});

  @override
  ConsumerState<WorkerHomeScreen> createState() => _WorkerHomeScreenState();
}

class _WorkerHomeScreenState extends ConsumerState<WorkerHomeScreen> {
  bool _isOnline = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initWorkerData();
    });
  }

  Future<void> _initWorkerData() async {
    final user = ref.read(authNotifierProvider).user;
    if (user == null || !user.isWorker) return;

    // Connect WebSocket
    ref.read(jobNotifierProvider.notifier).connectWorkerSocket(
      profession: 'plumber', // Ideally sourced from backend user profile
      token: user.token,
    );

    // Turn ON availability by default & update location so they appear in PostGIS searches
    setState(() => _isOnline = true);
    await ref.read(workerRepositoryProvider).setAvailability(true);
    _updateLocation();

    // Fetch previously open jobs
    ref.read(jobNotifierProvider.notifier).loadWorkerJobs('plumber');
  }

  Future<void> _updateLocation() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium);
      await ref.read(workerRepositoryProvider).updateLocation(
          pos.longitude, pos.latitude);
    } catch (_) {
      // Ignore location errors in UI for MVP
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(jobNotifierProvider);
    final user  = ref.watch(authNotifierProvider).user;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pro Mode: ${user?.name ?? 'Worker'}'),
            const Text('Live Job Feed', style: TextStyle(
              fontSize: 12, color: AppTheme.open, fontWeight: FontWeight.normal)),
          ],
        ),
        actions: [
          Row(
            children: [
              Text(_isOnline ? 'Online' : 'Offline',
                style: TextStyle(
                  color: _isOnline ? AppTheme.open : AppTheme.textMed,
                  fontSize: 14, fontWeight: FontWeight.w600,
                ),
              ),
              Switch(
                value: _isOnline,
                activeThumbColor: AppTheme.open,
                onChanged: (val) async {
                  setState(() => _isOnline = val);
                  await ref.read(workerRepositoryProvider).setAvailability(val);
                },
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppTheme.error),
            onPressed: () => ref.read(authNotifierProvider.notifier).logout(),
          ),
        ],
      ),
      body: !_isOnline
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.power_settings_new_rounded,
                      size: 64, color: AppTheme.textLow.withValues(alpha: 0.5)),
                  const SizedBox(height: 16),
                  const Text("You are currently offline.",
                      style: TextStyle(color: AppTheme.textMed, fontSize: 16)),
                  const SizedBox(height: 4),
                  const Text("Go online to receive nearby jobs in real-time.",
                      style: TextStyle(color: AppTheme.textLow, fontSize: 13)),
                ],
              ),
            )
          : state.liveJobs.isEmpty
              ? _buildScanningState()
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.liveJobs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (ctx, i) {
                    final job = state.liveJobs[i];
                    return _LiveJobCard(job);
                  },
                ),
    );
  }

  Widget _buildScanningState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.workerAccent.withValues(alpha: 0.1),
            ),
            child: const CircularProgressIndicator(
              color: AppTheme.open, strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 24),
          const Text("Scanning for nearby jobs...",
              style: TextStyle(color: AppTheme.open, fontSize: 18,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text("Keep the app open.\nNew requests will appear here instantly.",
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textLow, fontSize: 14)),
        ],
      ),
    );
  }
}

class _LiveJobCard extends StatelessWidget {
  const _LiveJobCard(this.job);
  final JobModel job;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.go('/worker/home/${job.id}'),
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.workerAccent, width: 1.5),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.flash_on_rounded, color: AppTheme.inProgress, size: 16),
                    const SizedBox(width: 4),
                    const Text('JUST NOW',
                      style: TextStyle(color: AppTheme.inProgress,
                          fontSize: 11, fontWeight: FontWeight.w800)),
                  ],
                ),
                Text(
                  '1.2 km away', // Mocked distance
                  style: const TextStyle(color: AppTheme.textLow, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              job.category.displayName,
              style: const TextStyle(
                color: AppTheme.textHigh, fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              '${job.clientName} needs help: ${job.description}',
              maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppTheme.textHigh, fontSize: 14),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, color: AppTheme.textLow, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(job.addressLabel ?? 'Cairo',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppTheme.textMed, fontSize: 13)),
                ),
                Text(
                  '${job.proposedPrice.toStringAsFixed(0)} EGP',
                  style: const TextStyle(
                    color: AppTheme.textHigh, fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
