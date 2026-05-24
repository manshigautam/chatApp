class UserModel {
  final String? name;
  final String? email;
  final String? phone;
  final String? token;

  UserModel({this.name, this.email, this.phone, this.token});

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      name: json['name'],
      email: json['email'],
      phone: json['phone'],
      token: json['token'],
    );
  }
}
