import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object> get props => [];
}

class LoginRequestedEvent extends AuthEvent {
  final String email;
  final String password;

  const LoginRequestedEvent({required this.email, required this.password});

  @override
  List<Object> get props => [email, password];
}

class RegisterRequestedEvent extends AuthEvent {
  final String name;
  final String email;
  final String password;
  final String phone;
  final String semesterId;
  final String courseId;
  final String gender;

  const RegisterRequestedEvent({
    required this.name,
    required this.email,
    required this.password,
    required this.phone,
    required this.semesterId,
    required this.courseId,
    required this.gender,
  });

  @override
  List<Object> get props => [name, email, password, phone, semesterId, courseId, gender];
}

class LogoutRequestedEvent extends AuthEvent {}
