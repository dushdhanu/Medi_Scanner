import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FamilyProfile {
  final String id;
  final String nameEn;
  final String nameSi;
  final int colorValue;
  final int iconCodePoint;
  final List<String> allergies;
  final List<String> conditions;

  const FamilyProfile({
    required this.id,
    required this.nameEn,
    required this.nameSi,
    required this.colorValue,
    required this.iconCodePoint,
    this.allergies = const [],
    this.conditions = const [],
  });

  Color get color => Color(colorValue);
  bool get hasHealthGuard => allergies.isNotEmpty || conditions.isNotEmpty;
  int get healthGuardCount => allergies.length + conditions.length;

  IconData get icon {
    switch (id) {
      case 'father':
        return Icons.elderly_rounded;
      case 'mother':
        return Icons.elderly_woman_rounded;
      case 'child':
        return Icons.child_care_rounded;
      case 'self':
        return Icons.person_rounded;
      default:
        return Icons.face_rounded;
    }
  }

  FamilyProfile copyWith({
    String? id,
    String? nameEn,
    String? nameSi,
    int? colorValue,
    int? iconCodePoint,
    List<String>? allergies,
    List<String>? conditions,
  }) {
    return FamilyProfile(
      id: id ?? this.id,
      nameEn: nameEn ?? this.nameEn,
      nameSi: nameSi ?? this.nameSi,
      colorValue: colorValue ?? this.colorValue,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      allergies: allergies ?? this.allergies,
      conditions: conditions ?? this.conditions,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nameEn': nameEn,
      'nameSi': nameSi,
      'colorValue': colorValue,
      'iconCodePoint': iconCodePoint,
      'allergies': allergies,
      'conditions': conditions,
    };
  }

  factory FamilyProfile.fromJson(Map<String, dynamic> json) {
    return FamilyProfile(
      id: json['id']?.toString() ?? 'self',
      nameEn: json['nameEn']?.toString() ?? 'Myself',
      nameSi: json['nameSi']?.toString() ?? 'මම',
      colorValue: json['colorValue'] is int
          ? json['colorValue'] as int
          : const Color(0xFF2563EB).toARGB32(),
      iconCodePoint: json['iconCodePoint'] is int
          ? json['iconCodePoint'] as int
          : Icons.person_rounded.codePoint,
      allergies: _parseStringList(json['allergies']),
      conditions: _parseStringList(json['conditions']),
    );
  }

  static List<String> _parseStringList(dynamic raw) {
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return const [];
  }

  /// Common bilingual drug allergy presets
  static const List<Map<String, String>> presetAllergies = [
    {'id': 'Penicillin', 'en': 'Penicillin / Amoxicillin', 'si': 'පෙනිසිලින්'},
    {'id': 'Sulfa Drugs', 'en': 'Sulfa Drugs', 'si': 'සල්ෆා ඖෂධ'},
    {'id': 'NSAIDs', 'en': 'NSAIDs / Ibuprofen', 'si': 'වේදනා නාශක (NSAIDs)'},
    {'id': 'Aspirin', 'en': 'Aspirin', 'si': 'ඇස්පිරින්'},
    {'id': 'Paracetamol', 'en': 'Paracetamol', 'si': 'පැරසිටමෝල්'},
    {'id': 'Cephalosporins', 'en': 'Cephalosporins', 'si': 'සෙෆලොස්පොරින්'},
    {'id': 'Codeine / Opioids', 'en': 'Codeine / Opioids', 'si': 'කෝඩීන් / ඔපියොයිඩ්'},
    {'id': 'Lactose', 'en': 'Lactose / Dairy', 'si': 'ලැක්ටෝස්'},
  ];

  /// Common bilingual chronic / clinical condition presets
  static const List<Map<String, String>> presetConditions = [
    {'id': 'Pregnancy', 'en': 'Pregnancy', 'si': 'ගර්භණී තත්ත්වය'},
    {'id': 'Breastfeeding', 'en': 'Breastfeeding', 'si': 'මව්කිරි දීම'},
    {'id': 'Diabetes', 'en': 'Diabetes', 'si': 'දියවැඩියාව'},
    {'id': 'Hypertension', 'en': 'High Blood Pressure', 'si': 'අධි රුධිර පීඩනය'},
    {'id': 'Asthma', 'en': 'Asthma', 'si': 'ඇදුම'},
    {'id': 'Gastritis', 'en': 'Gastritis / Ulcer', 'si': 'ගැස්ට්‍රයිටිස්'},
    {'id': 'Kidney Disease', 'en': 'Kidney Disease', 'si': 'වකුගඩු රෝග'},
    {'id': 'Liver Disease', 'en': 'Liver Disease', 'si': 'අක්මා රෝග'},
    {'id': 'Heart Disease', 'en': 'Heart Disease', 'si': 'හෘද රෝග'},
    {'id': 'G6PD Deficiency', 'en': 'G6PD Deficiency', 'si': 'G6PD ඌනතාවය'},
  ];

  /// Preset default Sri Lankan family members
  static const List<FamilyProfile> defaultProfiles = [
    FamilyProfile(
      id: 'self',
      nameEn: 'Myself',
      nameSi: 'මම',
      colorValue: 0xFF2563EB, // Royal Blue
      iconCodePoint: 0xe491, // person_rounded
    ),
    FamilyProfile(
      id: 'father',
      nameEn: 'Father',
      nameSi: 'තාත්තා',
      colorValue: 0xFF0284C7, // Sky Blue
      iconCodePoint: 0xea39, // elderly_rounded
    ),
    FamilyProfile(
      id: 'mother',
      nameEn: 'Mother',
      nameSi: 'අම්මා',
      colorValue: 0xFF7C3AED, // Soft Purple
      iconCodePoint: 0xea3a, // elderly_woman_rounded
    ),
    FamilyProfile(
      id: 'child',
      nameEn: 'Child / Baby',
      nameSi: 'බබා / දරුවා',
      colorValue: 0xFF0D9488, // Teal
      iconCodePoint: 0xea2c, // child_care_rounded
    ),
  ];

  static const String _prefKeyCustomProfiles = 'mediscan_custom_family_profiles';
  static const String _prefKeyHealthMap = 'mediscan_family_health_guard_v1';
  static const String _prefKeyActiveScanProfile = 'mediscan_active_scan_profile_id';

  /// Load all family profiles (defaults + custom) hydrated with saved allergies & conditions
  static Future<List<FamilyProfile>> getAllProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    final customListJson = prefs.getStringList(_prefKeyCustomProfiles);
    final healthMapRaw = prefs.getString(_prefKeyHealthMap);

    Map<String, dynamic> healthMap = {};
    if (healthMapRaw != null && healthMapRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(healthMapRaw);
        if (decoded is Map<String, dynamic>) {
          healthMap = decoded;
        }
      } catch (_) {}
    }

    final baseList = List<FamilyProfile>.from(defaultProfiles);
    if (customListJson != null && customListJson.isNotEmpty) {
      for (final str in customListJson) {
        try {
          final decoded = jsonDecode(str) as Map<String, dynamic>;
          baseList.add(FamilyProfile.fromJson(decoded));
        } catch (_) {}
      }
    }

    return baseList.map((profile) {
      final savedHealth = healthMap[profile.id];
      if (savedHealth is Map<String, dynamic>) {
        return profile.copyWith(
          allergies: _parseStringList(savedHealth['allergies']),
          conditions: _parseStringList(savedHealth['conditions']),
        );
      }
      return profile;
    }).toList();
  }

  /// Fetch a single profile by ID (hydrated with allergies & conditions)
  static Future<FamilyProfile> getProfileById(String id) async {
    final all = await getAllProfiles();
    return all.firstWhere(
      (p) => p.id == id,
      orElse: () => all.first,
    );
  }

  /// Save allergies and health conditions for any family member (default or custom)
  static Future<void> saveHealthProfile(
    String profileId, {
    required List<String> allergies,
    required List<String> conditions,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefKeyHealthMap);
    Map<String, dynamic> healthMap = {};
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          healthMap = decoded;
        }
      } catch (_) {}
    }

    healthMap[profileId] = {
      'allergies': allergies
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList(),
      'conditions': conditions
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList(),
    };

    await prefs.setString(_prefKeyHealthMap, jsonEncode(healthMap));
  }

  /// Remember which profile is selected as active for scanning
  static Future<String> getActiveScanProfileId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefKeyActiveScanProfile) ?? 'self';
  }

  static Future<void> setActiveScanProfileId(String profileId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKeyActiveScanProfile, profileId);
  }

  /// Add a new custom family profile
  static Future<void> addCustomProfile(FamilyProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    final customListJson = prefs.getStringList(_prefKeyCustomProfiles) ?? [];
    customListJson.add(jsonEncode(profile.toJson()));
    await prefs.setStringList(_prefKeyCustomProfiles, customListJson);
    if (profile.hasHealthGuard) {
      await saveHealthProfile(
        profile.id,
        allergies: profile.allergies,
        conditions: profile.conditions,
      );
    }
  }
}
