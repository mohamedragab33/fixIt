import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../domain/job_model.dart';
import '../../../core/di/providers.dart';

class JobDetailScreen extends ConsumerStatefulWidget {
  const JobDetailScreen({
    super.key,
    required this.jobId,
    this.workerView = false,
  });

  final String jobId;
  final bool   workerView;

  @override
  ConsumerState<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends ConsumerState<JobDetailScreen> {
  JobModel? _job;
  bool      _loading = true;
  String?   _err;

  final _bidAmountCtrl = TextEditingController();
  final _bidMsgCtrl    = TextEditingController();
  bool  _bidding       = false;

  @override
  void initState() {
    super.initState();
    _fetchJob();
  }

  @override
  void dispose() {
    _bidAmountCtrl.dispose();
    _bidMsgCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchJob() async {
    setState(() { _loading = true; _err = null; });
    try {
      final job = await ref.read(jobRepositoryProvider).getJobById(widget.jobId);
      setState(() { _job = job; _loading = false; });
    } catch (e) {
      setState(() { _err = e.toString(); _loading = false; });
    }
  }

  Future<void> _placeBid() async {
    final amtStr = _bidAmountCtrl.text.trim();
    if (amtStr.isEmpty) return;
    final amt = double.tryParse(amtStr) ?? 0.0;
    if (amt <= 0) return;

    setState(() => _bidding = true);
    try {
      await ref.read(jobRepositoryProvider).placeBid(
        jobId: widget.jobId, amount: amt, message: _bidMsgCtrl.text.trim(),
      );
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Bid placed successfully!'), backgroundColor: AppTheme.open,
      ));
      _bidAmountCtrl.clear(); _bidMsgCtrl.clear();
      _fetchJob();  // refresh to see my bid
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString()), backgroundColor: AppTheme.error,
      ));
    } finally {
      if (mounted) setState(() => _bidding = false);
    }
  }

  Future<void> _acceptBid(String bidId) async {
    try {
      await ref.read(jobRepositoryProvider).acceptBid(widget.jobId, bidId);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Bid accepted! Worker is on the way.'),
        backgroundColor: AppTheme.primary,
      ));
      _fetchJob();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString()), backgroundColor: AppTheme.error,
      ));
    }
  }

  Future<void> _cancelJob() async {
    final conf = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        title: const Text('Cancel Job', style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to cancel this job?',
            style: TextStyle(color: AppTheme.textMed)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false),
              child: const Text('No', style: TextStyle(color: AppTheme.textMed))),
          TextButton(onPressed: () => Navigator.pop(c, true),
              child: const Text('Yes, Cancel', style: TextStyle(color: AppTheme.error))),
        ],
      ),
    );
    if (conf != true) return;

    try {
      await ref.read(jobRepositoryProvider).cancelJob(widget.jobId);
      context.pop();  // Go back
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString()), backgroundColor: AppTheme.error,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_err != null || _job == null) return Scaffold(body: Center(child: Text(_err ?? 'Not found', style: const TextStyle(color: AppTheme.error))));

    final job = _job!;
    final user = ref.watch(authNotifierProvider).user;
    final isMyJob = user?.userId == job.clientId;
    final hasMyBid = job.bids.any((b) => b.workerId == user?.userId);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Job Details'),
        actions: [
          if (isMyJob && job.isOpen)
            IconButton(
              icon: const Icon(Icons.cancel_outlined, color: AppTheme.error),
              tooltip: 'Cancel Job',
              onPressed: _cancelJob,
            ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // ── Map Header ──────────────────────────────────────────────
          SliverToBoxAdapter(
            child: SizedBox(
              height: 200,
              child: Stack(
                children: [
                  FlutterMap(
                    options: MapOptions(
                      initialCenter: LatLng(job.latitude, job.longitude),
                      initialZoom: 15.0,
                      interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                    ),
                    children: [
                      TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'),
                      MarkerLayer(markers: [
                        Marker(
                          point: LatLng(job.latitude, job.longitude),
                          child: Icon(Icons.location_on, color: widget.workerView ? AppTheme.workerAccent : AppTheme.primary, size: 40),
                        ),
                      ]),
                    ],
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter, end: Alignment.bottomCenter,
                          colors: [Colors.black.withValues(alpha: 0.0), AppTheme.background],
                        ),
                      ),
                    ),
                  ),
                  // Status badge overlay
                  Positioned(
                    bottom: 16, right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.jobStatusColor(job.status.name),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 4)],
                      ),
                      child: Text(
                        job.status.name.toUpperCase().replaceAll('_', ' '),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // ── Details ─────────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(job.category.displayName,
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppTheme.textHigh)),
                          const SizedBox(height: 4),
                          Text('Posted by ${job.clientName}',
                              style: const TextStyle(fontSize: 14, color: AppTheme.textMed)),
                          Text(DateFormat('MMM d, h:mm a').format(job.createdAt.toLocal()),
                              style: const TextStyle(fontSize: 12, color: AppTheme.textLow)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('Budget', style: TextStyle(fontSize: 12, color: AppTheme.textMed)),
                        Text('${job.proposedPrice.toStringAsFixed(0)} EGP',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: widget.workerView ? AppTheme.workerAccent : AppTheme.primary)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                
                // Description Box
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardColor, borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF33334D)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Description', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textHigh)),
                      const SizedBox(height: 8),
                      Text(job.description, style: const TextStyle(fontSize: 15, color: AppTheme.textMed, height: 1.4)),
                      if (job.addressLabel != null && job.addressLabel!.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Divider(color: Color(0xFF33334D)),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.location_city, color: AppTheme.textLow, size: 16),
                            const SizedBox(width: 8),
                            Expanded(child: Text(job.addressLabel!, style: const TextStyle(color: AppTheme.textHigh))),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // ── Bids Section ──────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      job.bids.isEmpty ? 'No bids yet' : 'Bids (${job.bids.length})',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textHigh),
                    ),
                    if (isMyJob && job.bids.isNotEmpty)
                      Text(
                        job.isOpen ? 'Choose the best offer' : 'Winner selected',
                        style: TextStyle(fontSize: 12, color: job.isOpen ? AppTheme.primary : AppTheme.textLow, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Bid Form for Worker (only if OPEN and haven't bid yet)
                if (widget.workerView && job.isOpen && !hasMyBid) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.workerAccent.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.workerAccent.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Place your bid', style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textHigh, fontSize: 16)),
                        const SizedBox(height: 12),
                        AppTextField(controller: _bidAmountCtrl, label: 'Your Offer (EGP)', keyboardType: TextInputType.number, icon: Icons.payments_outlined),
                        const SizedBox(height: 12),
                        AppTextField(controller: _bidMsgCtrl, label: 'Message to Client (ETA, tools...)', maxLines: 2),
                        const SizedBox(height: 16),
                        AppButton(label: 'Submit Bid', onPressed: _placeBid, isLoading: _bidding, gradient: AppTheme.workerGradient),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Bid List
                for (final bid in job.bids)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.cardColor, borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: bid.isAccepted 
                          ? (widget.workerView ? AppTheme.workerAccent : AppTheme.open)
                          : const Color(0xFF33334D), 
                        width: bid.isAccepted ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 16, backgroundColor: Colors.white10,
                                  child: Text(bid.workerName[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 14)),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(bid.workerName, style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textHigh)),
                                    if (bid.workerProfession != null)
                                      Text(bid.workerProfession!.replaceAll('_', ' '), style: const TextStyle(fontSize: 11, color: AppTheme.textMed)),
                                  ],
                                ),
                              ],
                            ),
                            Text(
                              '${bid.amount.toStringAsFixed(0)} EGP',
                              style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800,
                                color: bid.isAccepted ? AppTheme.open : AppTheme.textHigh,
                              ),
                            ),
                          ],
                        ),
                        if (bid.message != null && bid.message!.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(8)),
                            child: Text('"${bid.message!}"', style: const TextStyle(color: AppTheme.textMed, fontSize: 13, fontStyle: FontStyle.italic)),
                          ),
                        ],
                        
                        // Action / Status
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              DateFormat('MMM d, h:mm a').format(bid.createdAt.toLocal()),
                              style: const TextStyle(color: AppTheme.textLow, fontSize: 11),
                            ),
                            if (bid.isAccepted)
                              const Text('🏆 ACCEPTED', style: TextStyle(color: AppTheme.open, fontWeight: FontWeight.w800, fontSize: 14))
                            else if (job.isOpen && isMyJob)
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primary, foregroundColor: Colors.white,
                                  elevation: 0, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                                ),
                                onPressed: () => _acceptBid(bid.bidId),
                                child: const Text('Accept Offer', style: TextStyle(fontWeight: FontWeight.w700)),
                              )
                            else if (bid.status == 'REJECTED')
                              const Text('REJECTED', style: TextStyle(color: AppTheme.error, fontWeight: FontWeight.bold, fontSize: 12))
                            else
                              const Text('PENDING', style: TextStyle(color: AppTheme.textMed, fontWeight: FontWeight.bold, fontSize: 12)),
                          ],
                        ),
                      ],
                    ),
                  ),

                if (job.bids.isEmpty && job.isOpen)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.hourglass_empty_rounded, size: 48, color: AppTheme.textLow.withValues(alpha: 0.5)),
                          const SizedBox(height: 12),
                          const Text('Waiting for workers to bid...', style: TextStyle(color: AppTheme.textMed)),
                        ],
                      ),
                    ),
                  ),
                  
                const SizedBox(height: 48), // Bottom padding
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
