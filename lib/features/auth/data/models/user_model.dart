import 'package:equatable/equatable.dart';

class UserModel extends Equatable {
  final int id;
  final String name;
  final String email;
  final String username;
  final String? gender;
  final int? formsId;
  final String role;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.username,
    this.gender,
    this.formsId,
    required this.role,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      username: json['username'] as String? ?? '',
      gender: json['gender'] as String?,
      formsId: json['forms_id'] as int?,
      role: json['role'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'username': username,
      'gender': gender,
      'forms_id': formsId,
      'role': role,
    };
  }

  @override
  List<Object?> get props => [id, name, email, username, gender, formsId, role];
}
