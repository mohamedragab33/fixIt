import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/theme.dart';
import '../../../auth/presentation/auth_notifier.dart';
import '../../domain/job_model.dart';
import '../job_notifier.dart';

class MyJobsScreen extends ConsumerStatefulWidget {
  const MyJobsScreen({super.key});

  @override
  ConsumerState<MyJobsScreen> createState() => _MyJobsScreenState();
}

class _MyJobsScreenState extends ConsumerState<MyJobsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(jobNotifierProvider.notifier).loadMyJobs();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(jobNotifierProvider);
    final user  = ref.watch(authNotifierProvider).user;

    return Scaffold(
      appBar: AppBar(
        title: Text('Hi, ${user?.name ?? 'Client'}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppTheme.error),
            onPressed: () {
              ref.read(authNotifierProvider.notifier).logout();
            },
          ),
        ],
      ),
      body: state.isLoading && state.myJobs.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : state.myJobs.isEmpty
              ? _buildEmpty()
              : RefreshIndicator(
                  onRefresh: () => ref.read(jobNotifierProvider.notifier).loadMyJobs(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: state.myJobs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (ctx, i) => _JobCard(state.myJobs[i]),
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primary,
        onPressed: () => context.go('/client/jobs/create'),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('New Job', style: TextStyle(
          color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.home_repair_service_rounded,
               size: 64, color: AppTheme.textMed.withValues(alpha: 0.5)),
          const SizedBox(height: 16),
          const Text("You haven't posted any jobs yet.",
              style: TextStyle(color: AppTheme.textMed, fontSize: 16)),
        ],
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard(this.job);
  final JobModel job;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.go('/client/jobs/${job.id}'),
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF3A3A5C), width: 1),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.jobStatusColor(job.status.name).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    job.status.name.toUpperCase(),
                    style: TextStyle(
                      color: AppTheme.jobStatusColor(job.status.name),
                      fontSize: 11, fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  DateFormat('MMM d, h:mm a').format(job.createdAt.toLocal()),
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
              job.description,
              maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppTheme.textMed, fontSize: 14),
            ),
            const SizedBox(height: 16),
            const Divider(color: Color(0xFF33334D)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.gavel_rounded, color: AppTheme.primary, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      job.bidCount == 0 ? 'No bids yet' : '${job.bidCount} Bids',
                      style: TextStyle(
                        color: job.bidCount > 0 ? AppTheme.primary : AppTheme.textLow,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${job.proposedPrice.toStringAsFixed(0)} EGP',
                  style: const TextStyle(
                    color: AppTheme.textHigh, fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
