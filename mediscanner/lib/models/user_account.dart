import 'dart:convert';

/// Represents a registered Medi Scan user account stored locally
class UserAccount {
  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String bloodGroup;
  final String age;
  final String passwordHash;
  final DateTime createdAt;

  const UserAccount({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone = '',
    this.bloodGroup = '',
    this.age = '',
    required this.passwordHash,
    required this.createdAt,
  });

  String get firstName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isNotEmpty && parts.first.isNotEmpty ? parts.first : 'User';
  }

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'MS';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserAccount copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phone,
    String? bloodGroup,
    String? age,
    String? passwordHash,
    DateTime? createdAt,
  }) {
    return UserAccount(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      age: age ?? this.age,
      passwordHash: passwordHash ?? this.passwordHash,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'bloodGroup': bloodGroup,
        'age': age,
        'passwordHash': passwordHash,
        'createdAt': createdAt.toIso8601String(),
      };

  factory UserAccount.fromJson(Map<String, dynamic> json) {
    return UserAccount(
      id: json['id']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? 'Medi Scan User',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      bloodGroup: json['bloodGroup']?.toString() ?? '',
      age: json['age']?.toString() ?? '',
      passwordHash: json['passwordHash']?.toString() ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  String toJsonString() => jsonEncode(toJson());

  factory UserAccount.fromJsonString(String source) {
    return UserAccount.fromJson(jsonDecode(source) as Map<String, dynamic>);
  }
}
