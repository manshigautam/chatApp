import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/storage_service.dart';
import '../models/user_model.dart';

class AuthRepository {
  final DioClient _dioClient;
  final StorageService _storageService;

  AuthRepository(this._dioClient, this._storageService);

  // Checks if user is already logged in and retrieves their details
  Future<UserModel?> getLoggedInUser() async {
    final token = await _storageService.getToken();
    if (token != null && token.isNotEmpty) {
      final userMap = await _storageService.getUser();
      if (userMap != null) {
        return UserModel.fromJson(userMap);
      }
    }
    return null;
  }

  // Performs user login and extracts token from headers
  Future<UserModel> login(String email, String password) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.login,
        data: {'email': email, 'password': password},
      );

      final responseData = response.data as Map<String, dynamic>;
      final status = responseData['status'];
      if (status != null && status != 200 && status != true) {
        throw ApiException(
          responseData['message']?.toString() ?? 'Login failed',
        );
      }

      // Extract JWT tokens from the response. The assignment API has returned
      // tokens in headers for some candidates and response bodies for others.
      final authHeader = response.headers.value('authorization');
      final refreshHeader = response.headers.value('refresh-token');
      final data =
          responseData['data'] as Map<String, dynamic>? ?? responseData;
      final bodyAccessToken =
          data['access'] ?? data['access_token'] ?? data['token'];

      if ((authHeader == null || authHeader.isEmpty) &&
          bodyAccessToken == null) {
        throw ApiException('JWT access token not found in login response');
      }

      // Strip "Bearer " prefix if present
      final rawToken =
          (authHeader?.isNotEmpty == true ? authHeader : bodyAccessToken)
              .toString();
      final jwtToken = rawToken
          .replaceAll(RegExp(r'^Bearer\s+', caseSensitive: false), '')
          .trim();
      final refreshToken =
          (refreshHeader ?? data['refresh'] ?? data['refresh_token'] ?? '')
              .toString()
              .trim();

      // Save tokens
      await _storageService.saveToken(jwtToken);
      if (refreshToken.isNotEmpty) {
        await _storageService.saveRefreshToken(refreshToken);
      }

      // Parse user details
      final userJson = (data['user'] as Map<String, dynamic>?) ?? data;
      final user = UserModel.fromJson(userJson);

      // Save user details
      await _storageService.saveUser(userJson);

      return user;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('An unexpected error occurred during login: $e');
    }
  }

  // Clears user session
  Future<void> logout() async {
    await _storageService.clearAll();
  }
}
