import 'package:dio/dio.dart';
import '../../../core/constants.dart';

class WorkerRepository {
  const WorkerRepository(this._dio);

  final Dio _dio;

  Future<void> updateLocation(double longitude, double latitude) =>
      _dio.patch('${AppConstants.workersPath}/location', data: {
        'longitude': longitude,
        'latitude':  latitude,
      });

  Future<void> setAvailability(bool available) =>
      _dio.patch('${AppConstants.workersPath}/availability', data: {
        'available': available,
      });
}
