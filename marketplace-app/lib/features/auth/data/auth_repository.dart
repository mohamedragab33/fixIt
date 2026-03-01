import 'package:dio/dio.dart';
import '../../../core/constants.dart';
import '../../../core/storage/token_storage.dart';
import '../../../shared/models/user_model.dart';

class AuthRepository {
  const AuthRepository(this._dio, this._storage);

  final Dio          _dio;
  final TokenStorage _storage;

  /// Authenticates with email+password, persists session, returns [UserModel].
  Future<UserModel> login(String email, String password) async {
    final res = await _dio.post(AppConstants.loginPath, data: {
      'email':    email,
      'password': password,
    });
    final user = UserModel.fromAuthResponse(res.data as Map<String, dynamic>);
    await _storage.saveSession(
      token:  user.token,
      userId: user.userId,
      role:   res.data['role'] as String,
      name:   user.name,
      email:  user.email,
    );
    return user;
  }

  /// Registers a new account, persists session, returns [UserModel].
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    required String role,          // 'CLIENT' or 'WORKER'
    String? profession,            // Required when role == 'WORKER'
  }) async {
    final body = <String, dynamic>{
      'name':     name,
      'email':    email,
      'password': password,
      'role':     role,
      if (profession != null) 'profession': profession,
    };
    final res = await _dio.post(AppConstants.registerPath, data: body);
    final user = UserModel.fromAuthResponse(res.data as Map<String, dynamic>);
    await _storage.saveSession(
      token:  user.token,
      userId: user.userId,
      role:   res.data['role'] as String,
      name:   user.name,
      email:  user.email,
    );
    return user;
  }

  /// Restores the session from secure storage on app launch.
  /// Returns null if no token is stored.
  Future<UserModel?> restoreSession() async {
    if (!await _storage.hasToken) return null;
    final token  = (await _storage.token)!;
    final userId = (await _storage.userId) ?? '';
    final role   = (await _storage.role)   ?? 'CLIENT';
    final name   = (await _storage.name)   ?? '';
    final email  = (await _storage.email)  ?? '';
    return UserModel.fromAuthResponse({
      'accessToken': token,
      'userId':      userId,
      'role':        role,
      'name':        name,
      'email':       email,
    });
  }

  /// Clears stored credentials (logout).
  Future<void> logout() => _storage.clear();
}
