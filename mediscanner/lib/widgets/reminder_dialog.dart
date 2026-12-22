import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/dose_reminder.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

class ReminderDialog extends StatefulWidget {
  final String medicineName;
  final bool isSinhala;
  final String? medicineId;
  final String profileId;

  const ReminderDialog({
    super.key,
    required this.medicineName,
    required this.isSinhala,
    this.medicineId,
    this.profileId = 'self',
  });

  static Future<bool?> show(
    BuildContext context, {
    required String medicineName,
    required bool isSinhala,
    String? medicineId,
    String profileId = 'self',
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => ReminderDialog(
        medicineName: medicineName,
        isSinhala: isSinhala,
        medicineId: medicineId,
        profileId: profileId,
      ),
    );
  }

  @override
  State<ReminderDialog> createState() => _ReminderDialogState();
}

class _ReminderDialogState extends State<ReminderDialog> {
  bool _morning = true;
  bool _afternoon = false;
  bool _night = true;
  String _mealTiming = 'After meals';
  bool _isSaving = false;

  Future<void> _saveReminders() async {
    if (!_morning && !_afternoon && !_night) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isSinhala
                ? 'කරුණාකර අවම වශයෙන් එක් වේලාවක්වත් තෝරන්න.'
                : 'Please select at least one dose time.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final med = widget.medicineName;
    final now = DateTime.now();
    final baseId = now.millisecondsSinceEpoch % 100000;

    final slots = <(String, String, int, int, int)>[
      if (_morning)
        (
          'morning',
          widget.isSinhala ? 'උදෑසන මාත්‍රාව (Morning)' : 'Morning Dose',
          8,
          0,
          baseId + 1,
        ),
      if (_afternoon)
        (
          'afternoon',
          widget.isSinhala ? 'දහවල් මාත්‍රාව (Afternoon)' : 'Afternoon Dose',
          13,
          0,
          baseId + 2,
        ),
      if (_night)
        (
          'night',
          widget.isSinhala ? 'රාත්‍රී මාත්‍රාව (Night)' : 'Night Dose',
          20,
          0,
          baseId + 3,
        ),
    ];

    for (final slot in slots) {
      final (slotKey, label, hour, minute, notifId) = slot;
      final reminder = DoseReminder(
        id: 'rem_${now.millisecondsSinceEpoch}_$slotKey',
        medicineName: med,
        medicineId: widget.medicineId,
        profileId: widget.profileId,
        timeSlot: slotKey,
        hour: hour,
        minute: minute,
        dosageNote: _mealTiming,
        isActive: true,
        notificationId: notifId,
        createdAt: now,
      );

      await DatabaseService.insertReminder(reminder);
      await NotificationService().scheduleMedicineReminder(
        id: notifId,
        medicineName: med,
        doseTimeLabel: '$label ($_mealTiming)',
        hour: hour,
        minute: minute,
        showConfirmation: slot == slots.first,
      );
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    Navigator.pop(context, true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isSinhala
              ? 'ඖෂධ මාත්‍රා මතක් කිරීම් ${slots.length}ක් සුරකින ලදී!'
              : '${slots.length} dosage reminder(s) saved to Today\'s Schedule!',
          style: widget.isSinhala ? GoogleFonts.notoSansSinhala() : null,
        ),
        backgroundColor: AppTheme.buttonColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final btnColor = AppTheme.getButtonColor(isDark);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: btnColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.alarm_add_rounded, color: btnColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.isSinhala ? 'මාත්‍රා වේලාවන් සකසන්න' : 'Set Dose Reminders',
              style: (widget.isSinhala
                      ? GoogleFonts.notoSansSinhala(fontWeight: FontWeight.bold)
                      : GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold))
                  .copyWith(fontSize: 16),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.medicineName,
              style: TextStyle(fontWeight: FontWeight.bold, color: btnColor),
            ),
            const SizedBox(height: 10),
            Text(
              widget.isSinhala
                  ? 'ඔබ මෙම ඖෂධය ලබා ගත යුතු වේලාවන් තෝරන්න:'
                  : 'Select the times you need to take this medicine:',
              style: TextStyle(
                fontSize: 13,
                color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(widget.isSinhala
                  ? 'උදෑසන (Morning - 08:00 AM)'
                  : 'Morning (08:00 AM)'),
              value: _morning,
              activeColor: btnColor,
              onChanged: (val) => setState(() => _morning = val ?? false),
            ),
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(widget.isSinhala
                  ? 'දහවල් (Afternoon - 01:00 PM)'
                  : 'Afternoon (01:00 PM)'),
              value: _afternoon,
              activeColor: btnColor,
              onChanged: (val) => setState(() => _afternoon = val ?? false),
            ),
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(widget.isSinhala
                  ? 'රාත්‍රී (Night - 08:00 PM)'
                  : 'Night (08:00 PM)'),
              value: _night,
              activeColor: btnColor,
              onChanged: (val) => setState(() => _night = val ?? false),
            ),
            const SizedBox(height: 10),
            Text(
              widget.isSinhala ? 'ආහාර සමඟ වේලාව:' : 'Meal Timing:',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: ['After meals', 'Before meals', 'With food', 'Anytime']
                  .map((timing) {
                final selected = _mealTiming == timing;
                return ChoiceChip(
                  selected: selected,
                  selectedColor: btnColor,
                  label: Text(
                    timing,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: selected ? Colors.white : null,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onSelected: (_) => setState(() => _mealTiming = timing),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(widget.isSinhala ? 'අවලංගුයි' : 'Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: btnColor,
            foregroundColor: Colors.white,
          ),
          onPressed: _isSaving ? null : _saveReminders,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(widget.isSinhala ? 'සකසන්න' : 'Save Reminder'),
        ),
      ],
    );
  }
}
