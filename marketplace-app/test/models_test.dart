import 'package:flutter_test/flutter_test.dart';
import 'package:marketplace_app/shared/models/user_model.dart';
import 'package:marketplace_app/features/jobs/domain/job_model.dart';
import 'package:marketplace_app/features/auth/domain/professions.dart';

void main() {
  group('UserModel parsing', () {
    test('Parses Client correctly', () {
      final json = {
        'userId': '123e4567',
        'name': 'Client 1',
        'email': 'client1@test.com',
        'role': 'CLIENT',
        'accessToken': 'ey...',
      };

      final user = UserModel.fromAuthResponse(json);
      expect(user.userId, '123e4567');
      expect(user.name, 'Client 1');
      expect(user.email, 'client1@test.com');
      expect(user.role, UserRole.client);
      expect(user.isClient, true);
      expect(user.isWorker, false);
      expect(user.token, 'ey...');
    });

    test('Parses Worker correctly', () {
      final json = {
        'userId': 'worker-idx',
        'name': 'Bob The Builder',
        'email': 'bob@test.com',
        'role': 'WORKER',
        'accessToken': 'ey...',
      };

      final user = UserModel.fromAuthResponse(json);
      expect(user.role, UserRole.worker);
      expect(user.isWorker, true);
      expect(user.isClient, false);
    });
  });

  group('JobModel & BidModel parsing', () {
    test('Parses Open Job without Bids successfully', () {
      final json = {
        'id': 'job-1',
        'clientId': 'client-1',
        'clientName': 'Alice',
        'category': 'PLUMBER',
        'description': 'Leaky pipe',
        'longitude': 31.0,
        'latitude': 30.0,
        'addressLabel': 'Home',
        'proposedPrice': 150.0,
        'status': 'OPEN',
        'bidCount': 0,
        'createdAt': '2023-10-10T10:00:00Z',
      };

      final job = JobModel.fromJson(json);
      expect(job.id, 'job-1');
      expect(job.category, ServiceCategory.plumber);
      expect(job.status, JobStatus.open);
      expect(job.isOpen, true);
      expect(job.bids, isEmpty);
      expect(job.proposedPrice, 150.0);
    });

    test('Parses Job with Bids and Enum parsing correctly', () {
      final json = {
        'id': 'job-2',
        'clientId': 'client-2',
        'clientName': 'Bob',
        'category': 'AC_REPAIR',
        'description': 'AC broken',
        'longitude': 31.0,
        'latitude': 30.0,
        'proposedPrice': 500,
        'status': 'IN_PROGRESS',
        'bidCount': 1,
        'createdAt': '2023-10-10T10:00:00Z',
        'expiresAt': '2023-10-11T10:00:00Z',
        'bids': [
          {
            'bidId': 'bid-1',
            'jobId': 'job-2',
            'workerId': 'worker-1',
            'workerName': 'W',
            'workerProfession': 'AC_REPAIR',
            'amount': 450,
            'message': 'Can do it today',
            'status': 'ACCEPTED',
            'createdAt': '2023-10-10T11:00:00Z',
          }
        ]
      };

      final job = JobModel.fromJson(json);
      expect(job.category, ServiceCategory.acRepair);
      expect(job.status, JobStatus.inProgress);
      expect(job.isInProgress, true);
      expect(job.expiresAt, isNotNull);
      
      expect(job.bids.length, 1);
      final bid = job.bids.first;
      expect(bid.amount, 450.0);
      expect(bid.isAccepted, true);
      expect(bid.isPending, false);
    });

    test('Handles null addressLabel safely', () {
      final json = {
        'id': 'job-3',
        'clientId': 'uid',
        'clientName': 'Name',
        'category': 'OTHER',
        'description': 'Desc',
        'longitude': 1.0,
        'latitude': 1.0,
        'proposedPrice': 1,
        'status': 'EXPIRED',
        'createdAt': '2023-10-10T10:00:00.000Z',
      };
      
      final job = JobModel.fromJson(json);
      expect(job.addressLabel, isNull);
      expect(job.status, JobStatus.expired);
    });
  });

  group('ServiceCategory Enum Mapping', () {
    test('Maps string from DB -> Enum API -> UI Name successfully', () {
      final rawDbValue = 'ELECTRICIAN';
      final category = ServiceCategory.fromApi(rawDbValue);
      
      expect(category, ServiceCategory.electrician);
      expect(category.displayName, 'Electrician');
      expect(category.apiValue, 'ELECTRICIAN');

      // Now match it to what the Professions UI mapping expects!
      final matchedProfessionDef = Professions.all.firstWhere((p) => p.apiValue == category.apiValue);
      expect(matchedProfessionDef.displayName, 'Electrician');
      expect(matchedProfessionDef.icon, '⚡');
    });

    test('Defaults unknown categories gracefully fallback', () {
      final category = ServiceCategory.fromApi('SUPER_WEIRD_FUTURE_CATEGORY');
      expect(category, ServiceCategory.other);
      expect(category.displayName, 'Other');
    });
  });
}
