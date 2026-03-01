import 'package:dio/dio.dart';
import '../../../core/constants.dart';
import '../domain/job_model.dart';

class JobRepository {
  const JobRepository(this._dio);

  final Dio _dio;

  Future<JobModel> createJob({
    required String   category,
    required String   description,
    required double   longitude,
    required double   latitude,
    required String   addressLabel,
    required double   proposedPrice,
  }) async {
    final res = await _dio.post(AppConstants.jobsPath, data: {
      'category':     category,
      'description':  description,
      'longitude':    longitude,
      'latitude':     latitude,
      'addressLabel': addressLabel,
      'proposedPrice': proposedPrice,
    });
    return JobModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<JobModel>> getMyJobs() async {
    final res = await _dio.get(AppConstants.myJobsPath);
    return (res.data as List)
        .map((j) => JobModel.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  Future<List<JobModel>> getOpenJobsByCategory(String category) async {
    final res = await _dio.get('${AppConstants.jobsPath}?category=$category');
    return (res.data as List)
        .map((j) => JobModel.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  Future<JobModel> getJobById(String jobId) async {
    final res = await _dio.get('${AppConstants.jobsPath}/$jobId');
    return JobModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> cancelJob(String jobId) =>
      _dio.post(AppConstants.cancelJobPath(jobId));

  Future<BidModel> placeBid({
    required String jobId,
    required double amount,
    String? message,
  }) async {
    final res = await _dio.post(AppConstants.placeBidPath(jobId), data: {
      'jobId':   jobId,
      'amount':  amount,
      'message': message,
    });
    return BidModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> acceptBid(String jobId, String bidId) =>
      _dio.post(AppConstants.acceptBidPath(jobId, bidId));
}
