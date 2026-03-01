import 'package:equatable/equatable.dart';

enum UserRole { client, worker }

class UserModel extends Equatable {
  const UserModel({
    required this.userId,
    required this.name,
    required this.email,
    required this.role,
    required this.token,
  });

  final String   userId;
  final String   name;
  final String   email;
  final UserRole role;
  final String   token;

  bool get isClient => role == UserRole.client;
  bool get isWorker => role == UserRole.worker;

  factory UserModel.fromAuthResponse(Map<String, dynamic> json) {
    return UserModel(
      userId: json['userId'] as String,
      name:   json['name']   as String,
      email:  json['email']  as String,
      role:   (json['role'] as String).toLowerCase() == 'worker'
                ? UserRole.worker
                : UserRole.client,
      token:  json['accessToken'] as String,
    );
  }

  @override
  List<Object?> get props => [userId, email, role];
}
