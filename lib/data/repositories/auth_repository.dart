import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/api_constants.dart';
import '../models/user_model.dart';

class AuthRepository {
  Future<UserModel> login(String email, String password) async {
    var request = http.MultipartRequest('POST', Uri.parse(ApiConstants.loginEndpoint));
    request.fields['login_id'] = email;
    request.fields['password'] = password;

    var streamedResponse = await request.send();
    var response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200 || response.statusCode == 201) {
      var data = jsonDecode(response.body);
      // Adjust parsing based on actual API response structure
      // For now, assuming basic structure where status/success indicates if it worked
      if (data['status'] == true || data['status'] == 1 || data['success'] == true) {
        return UserModel.fromJson(data['data'] ?? {});
      } else if (data['status'] == false || data['status'] == 0 || data['success'] == false) {
          throw Exception(data['message'] ?? 'Login failed');
      } else {
          // If no status is returned, maybe we just parse it directly or check for error message
          if(data.containsKey('error') || data.containsKey('message')) {
             throw Exception(data['error'] ?? data['message']);
          }
          return UserModel.fromJson(data);
      }
    } else {
      throw Exception('Server error: ${response.statusCode}');
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String semesterId,
    required String courseId,
    required String gender,
  }) async {
    var request = http.MultipartRequest('POST', Uri.parse(ApiConstants.registerEndpoint));
    request.fields['name'] = name;
    request.fields['email'] = email;
    request.fields['address'] = '';
    request.fields['city'] = '';
    request.fields['college_institute'] = '';
    request.fields['package_id'] = '';
    request.fields['login_id'] = '';
    request.fields['password'] = password;
    request.fields['phone'] = phone;
    request.fields['semester_id'] = semesterId;
    request.fields['course_id'] = courseId;
    request.fields['gender'] = gender;

    var streamedResponse = await request.send();
    var response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200 || response.statusCode == 201) {
      var data = jsonDecode(response.body);
      if (data['status'] == true || data['status'] == 1 || data['success'] == true) {
        return;
      } else if (data['status'] == false || data['status'] == 0 || data['success'] == false) {
          throw Exception(data['message'] ?? 'Registration failed');
      } else {
          if(data.containsKey('error') || data.containsKey('message')) {
             throw Exception(data['error'] ?? data['message']);
          }
          return;
      }
    } else {
      throw Exception('Server error: ${response.statusCode}');
    }
  }
}
