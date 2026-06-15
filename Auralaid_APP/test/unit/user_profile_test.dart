import 'dart:convert';

import 'package:auralaid_mobile/models/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('UserProfile round-trips JSON', () {
    const original = UserProfile(
      displayName: 'Test User',
      phone: '+1 234',
      guardianPhone: '+1 999',
      gender: 'Other',
      dateOfBirth: DateTime(2001, 2, 3),
      avatarIndex: 2,
      updatedAt: DateTime.utc(2026, 4, 14, 12, 0),
    );
    final map = original.toJson();
    final decoded = json.decode(json.encode(map)) as Map<String, dynamic>;
    final restored = UserProfile.fromJson(decoded);
    expect(restored, isNotNull);
    expect(restored!.displayName, original.displayName);
    expect(restored.phone, original.phone);
    expect(restored.guardianPhone, original.guardianPhone);
    expect(restored.gender, original.gender);
    expect(restored.dateOfBirth, original.dateOfBirth);
    expect(restored.avatarIndex, original.avatarIndex);
  });
}
