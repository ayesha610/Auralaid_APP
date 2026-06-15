import 'package:flutter/material.dart';

import '../theme/bionic_theme.dart';

/// On-device user profile (JSON-serializable). Not sent to cloud by this layer.
class UserProfile {
  const UserProfile({
    required this.displayName,
    required this.phone,
    required this.guardianPhone,
    required this.gender,
    required this.dateOfBirth,
    required this.avatarIndex,
    required this.updatedAt,
  });

  static const int currentSchemaVersion = 1;

  final String displayName;
  final String phone;
  final String guardianPhone;
  final String gender;
  final DateTime dateOfBirth;
  final int avatarIndex;
  final DateTime updatedAt;

  static List<Color> get avatarPalette => [
        BionicTheme.primary,
        BionicTheme.safe,
        BionicTheme.danger,
        const Color(0xFF9D4EDD),
      ];

  static UserProfile get defaults => UserProfile(
        displayName: 'Alex Chen',
        phone: '+1 (555) 019-2834',
        guardianPhone: '+1 (555) 999-8888',
        gender: 'Male',
        dateOfBirth: DateTime(1995, 8, 15),
        avatarIndex: 0,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
      );

  Color get avatarColor =>
      avatarPalette[avatarIndex.clamp(0, avatarPalette.length - 1)];

  UserProfile copyWith({
    String? displayName,
    String? phone,
    String? guardianPhone,
    String? gender,
    DateTime? dateOfBirth,
    int? avatarIndex,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      displayName: displayName ?? this.displayName,
      phone: phone ?? this.phone,
      guardianPhone: guardianPhone ?? this.guardianPhone,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      avatarIndex: avatarIndex ?? this.avatarIndex,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': currentSchemaVersion,
        'displayName': displayName,
        'phone': phone,
        'guardianPhone': guardianPhone,
        'gender': gender,
        'dob': '${dateOfBirth.year}-${dateOfBirth.month.toString().padLeft(2, '0')}-${dateOfBirth.day.toString().padLeft(2, '0')}',
        'avatarIndex': avatarIndex,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  static UserProfile? fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return null;
    }
    final v = json['schemaVersion'];
    final version = v is int ? v : int.tryParse(v?.toString() ?? '') ?? 1;
    if (version < 1 || version > currentSchemaVersion) {
      return null;
    }
    final dobStr = json['dob']?.toString();
    DateTime dob;
    if (dobStr != null && dobStr.length >= 10) {
      final parts = dobStr.split('-');
      if (parts.length == 3) {
        dob = DateTime(
          int.tryParse(parts[0]) ?? 1990,
          int.tryParse(parts[1]) ?? 1,
          int.tryParse(parts[2]) ?? 1,
        );
      } else {
        dob = defaults.dateOfBirth;
      }
    } else {
      dob = defaults.dateOfBirth;
    }
    final updated = DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
        DateTime.now();
    return UserProfile(
      displayName: json['displayName']?.toString() ?? defaults.displayName,
      phone: json['phone']?.toString() ?? defaults.phone,
      guardianPhone:
          json['guardianPhone']?.toString() ?? defaults.guardianPhone,
      gender: json['gender']?.toString() ?? defaults.gender,
      dateOfBirth: dob,
      avatarIndex: (json['avatarIndex'] is int)
          ? json['avatarIndex'] as int
          : int.tryParse(json['avatarIndex']?.toString() ?? '') ??
              defaults.avatarIndex,
      updatedAt: updated,
    );
  }
}
