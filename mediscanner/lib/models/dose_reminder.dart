import 'package:flutter/material.dart';

/// Persistent scheduled daily medicine reminder stored in SQLite
class DoseReminder {
  final String id;
  final String medicineName;
  final String? medicineId;
  final String profileId;
  final String timeSlot; // 'morning', 'afternoon', 'night', 'custom'
  final int hour;
  final int minute;
  final String dosageNote;
  final bool isActive;
  final int notificationId;
  final DateTime createdAt;

  const DoseReminder({
    required this.id,
    required this.medicineName,
    this.medicineId,
    this.profileId = 'self',
    required this.timeSlot,
    required this.hour,
    required this.minute,
    this.dosageNote = '',
    this.isActive = true,
    required this.notificationId,
    required this.createdAt,
  });

  String get formattedTime {
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final period = hour < 12 ? 'AM' : 'PM';
    return '${h12.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $period';
  }

  String get slotLabelEn {
    switch (timeSlot) {
      case 'morning':
        return 'Morning';
      case 'afternoon':
        return 'Afternoon';
      case 'night':
        return 'Night';
      default:
        if (hour < 12) return 'Morning';
        if (hour < 17) return 'Afternoon';
        return 'Night';
    }
  }

  String get slotLabelSi {
    switch (timeSlot) {
      case 'morning':
        return 'උදෑසන';
      case 'afternoon':
        return 'දහවල්';
      case 'night':
        return 'රාත්‍රී';
      default:
        if (hour < 12) return 'උදෑසන';
        if (hour < 17) return 'දහවල්';
        return 'රාත්‍රී';
    }
  }

  IconData get slotIcon {
    switch (timeSlot) {
      case 'morning':
        return Icons.wb_sunny_rounded;
      case 'afternoon':
        return Icons.light_mode_rounded;
      case 'night':
        return Icons.nights_stay_rounded;
      default:
        if (hour < 12) return Icons.wb_sunny_rounded;
        if (hour < 17) return Icons.light_mode_rounded;
        return Icons.nights_stay_rounded;
    }
  }

  String get resolvedPeriodKey {
    if (timeSlot == 'morning' || timeSlot == 'afternoon' || timeSlot == 'night') {
      return timeSlot;
    }
    if (hour < 12) return 'morning';
    if (hour < 17) return 'afternoon';
    return 'night';
  }

  DoseReminder copyWith({
    String? id,
    String? medicineName,
    String? medicineId,
    String? profileId,
    String? timeSlot,
    int? hour,
    int? minute,
    String? dosageNote,
    bool? isActive,
    int? notificationId,
    DateTime? createdAt,
  }) {
    return DoseReminder(
      id: id ?? this.id,
      medicineName: medicineName ?? this.medicineName,
      medicineId: medicineId ?? this.medicineId,
      profileId: profileId ?? this.profileId,
      timeSlot: timeSlot ?? this.timeSlot,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      dosageNote: dosageNote ?? this.dosageNote,
      isActive: isActive ?? this.isActive,
      notificationId: notificationId ?? this.notificationId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'medicine_name': medicineName,
      'medicine_id': medicineId,
      'profile_id': profileId,
      'time_slot': timeSlot,
      'hour': hour,
      'minute': minute,
      'dosage_note': dosageNote,
      'is_active': isActive ? 1 : 0,
      'notification_id': notificationId,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory DoseReminder.fromMap(Map<String, dynamic> map) {
    return DoseReminder(
      id: map['id']?.toString() ?? '',
      medicineName: map['medicine_name']?.toString() ?? '',
      medicineId: map['medicine_id']?.toString(),
      profileId: map['profile_id']?.toString() ?? 'self',
      timeSlot: map['time_slot']?.toString() ?? 'morning',
      hour: (map['hour'] as num?)?.toInt() ?? 8,
      minute: (map['minute'] as num?)?.toInt() ?? 0,
      dosageNote: map['dosage_note']?.toString() ?? '',
      isActive: ((map['is_active'] as num?)?.toInt() ?? 1) == 1,
      notificationId: (map['notification_id'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['created_at'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }
}

/// Represents a single active dose due today along with its taken status
/// and linked pill inventory count (if saved in Vault).
class TodayDoseItem {
  final DoseReminder reminder;
  final bool isTakenToday;
  final DateTime? takenAt;
  final int? linkedRemainingPills;

  const TodayDoseItem({
    required this.reminder,
    required this.isTakenToday,
    this.takenAt,
    this.linkedRemainingPills,
  });

  TodayDoseItem copyWith({
    DoseReminder? reminder,
    bool? isTakenToday,
    DateTime? takenAt,
    int? linkedRemainingPills,
  }) {
    return TodayDoseItem(
      reminder: reminder ?? this.reminder,
      isTakenToday: isTakenToday ?? this.isTakenToday,
      takenAt: takenAt ?? this.takenAt,
      linkedRemainingPills: linkedRemainingPills ?? this.linkedRemainingPills,
    );
  }
}
