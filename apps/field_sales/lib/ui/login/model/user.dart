import 'package:equatable/equatable.dart';

enum UserRole { rep, manager }

class User extends Equatable {
  const User({required this.id, required this.email, required this.role});

  factory User.fromClaims(Map<String, dynamic> claims) {
    return User(
      id: claims['sub'] as String,
      email: claims['email'] as String,
      role: claims['role'] == 'manager' ? UserRole.manager : UserRole.rep,
    );
  }

  final String id;
  final String email;
  final UserRole role;

  bool get isManager => role == UserRole.manager;

  @override
  List<Object?> get props => [id, email, role];
}
