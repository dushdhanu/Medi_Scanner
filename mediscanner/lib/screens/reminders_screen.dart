import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/dose_reminder.dart';
import '../models/family_profile.dart';
import '../models/medicine_analysis_result.dart';
import '../services/database_service.dart';
import '../services/language_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

/// Full Today's Dose Schedule & Reminders Manager Screen
class RemindersScreen extends StatefulWidget {
  final String initialProfileId;
  final int initialTabIndex;

  const RemindersScreen({
    super.key,
    this.initialProfileId = 'all',
    this.initialTabIndex = 0,
  });

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<TodayDoseItem> _todayDoses = [];
  List<DoseReminder> _allReminders = [];
  List<FamilyProfile> _profiles = FamilyProfile.defaultProfiles;
  List<MedicineAnalysisResult> _vaultMedicines = [];
  String _selectedProfileId = 'all';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _selectedProfileId = widget.initialProfileId;
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final profiles = await FamilyProfile.getAllProfiles();
      final meds = await DatabaseService.getAllMedicines();
      final today = await DatabaseService.getTodayDoses(
        profileId: _selectedProfileId,
      );
      final all = await DatabaseService.getAllReminders(
        profileId: _selectedProfileId,
      );

      if (mounted) {
        setState(() {
          _profiles = profiles;
          _vaultMedicines = meds;
          _todayDoses = today;
          _allReminders = all;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  FamilyProfile _resolveProfile(String id) {
    return _profiles.firstWhere(
      (p) => p.id == id,
      orElse: () => FamilyProfile.defaultProfiles.first,
    );
  }

  Future<void> _toggleDoseTaken(TodayDoseItem item) async {
    final nextTaken = !item.isTakenToday;
    final updatedPills = await DatabaseService.setDoseTaken(
      item.reminder,
      nextTaken,
    );
    await _loadData();

    if (!mounted) return;

    if (nextTaken && updatedPills != null && updatedPills <= 2) {
      await NotificationService().showRefillAlert(
        medicineName: item.reminder.medicineName,
        remainingPills: updatedPills,
      );
    }

    if (!mounted) return;
    final pillNote = updatedPills != null
        ? ' • $updatedPills pills remaining'
        : '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: nextTaken ? const Color(0xFF16A34A) : AppTheme.buttonColor,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          nextTaken
              ? '✓ ${item.reminder.medicineName} taken!$pillNote'
              : 'Marked ${item.reminder.medicineName} as not taken$pillNote',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Future<void> _toggleReminderActive(DoseReminder reminder, bool active) async {
    await DatabaseService.toggleReminderActive(reminder.id, active);
    if (active) {
      await NotificationService().scheduleMedicineReminder(
        id: reminder.notificationId,
        medicineName: reminder.medicineName,
        doseTimeLabel: '${reminder.slotLabelEn} (${reminder.dosageNote})',
        hour: reminder.hour,
        minute: reminder.minute,
        showConfirmation: false,
      );
    } else {
      await NotificationService().cancelReminder(reminder.notificationId);
    }
    await _loadData();
  }

  Future<void> _deleteReminder(DoseReminder reminder) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Delete Reminder?'),
        content: Text(
          'Remove ${reminder.medicineName} (${reminder.formattedTime}) from your schedule?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await NotificationService().cancelReminder(reminder.notificationId);
      await DatabaseService.deleteReminder(reminder.id);
      await _loadData();
    }
  }

  Future<void> _openAddEditSheet({DoseReminder? existing}) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nameController =
        TextEditingController(text: existing?.medicineName ?? '');
    final noteController =
        TextEditingController(text: existing?.dosageNote ?? 'After meals');
    String? linkedMedId = existing?.medicineId;
    String profileId = existing?.profileId ??
        (_selectedProfileId == 'all' ? 'self' : _selectedProfileId);
    String slot = existing?.timeSlot ?? 'morning';
    TimeOfDay selectedTime = TimeOfDay(
      hour: existing?.hour ?? 8,
      minute: existing?.minute ?? 0,
    );

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final btnColor = AppTheme.getButtonColor(isDark);
            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              decoration: BoxDecoration(
                color: AppTheme.getBackground(isDark),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(26)),
                border: Border.all(color: AppTheme.getBorder(isDark)),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.alarm_add_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                existing == null
                                    ? 'Add Dose Reminder'
                                    : 'Edit Dose Reminder',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'ඖෂධ මාත්‍රා මතක් කිරීමක් සකසන්න',
                                style: GoogleFonts.notoSansSinhala(
                                  fontSize: 11,
                                  color: AppTheme.getPrimary(isDark),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Quick pick from Saved Vault medicines
                      if (_vaultMedicines.isNotEmpty) ...[
                        Text(
                          'Quick Pick from Vault (සුරැකි ඖෂධ වලින් තෝරන්න)',
                          style: GoogleFonts.notoSansSinhala(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.getTextSecondary(isDark),
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 38,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: _vaultMedicines.length,
                            itemBuilder: (_, idx) {
                              final m = _vaultMedicines[idx];
                              final isPicked = linkedMedId == m.id;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  selected: isPicked,
                                  selectedColor: btnColor,
                                  label: Text(
                                    m.english.brandName,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: isPicked ? Colors.white : null,
                                    ),
                                  ),
                                  onSelected: (_) {
                                    setModalState(() {
                                      linkedMedId = m.id;
                                      nameController.text = m.english.brandName;
                                      profileId = m.profileId;
                                    });
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      TextField(
                        controller: nameController,
                        decoration: InputDecoration(
                          labelText: 'Medicine Name (ඖෂධයේ නම)',
                          prefixIcon: const Icon(Icons.medication_rounded),
                          filled: true,
                          fillColor: AppTheme.getCard(isDark),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Family Member selector
                      Text(
                        'Family Member (පවුලේ සාමාජිකයා)',
                        style: GoogleFonts.notoSansSinhala(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.getTextSecondary(isDark),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _profiles.map((p) {
                          final selected = profileId == p.id;
                          return ChoiceChip(
                            selected: selected,
                            selectedColor: btnColor,
                            avatar: Icon(
                              p.icon,
                              size: 15,
                              color: selected ? Colors.white : p.color,
                            ),
                            label: Text(
                              '${p.nameEn} (${p.nameSi})',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: selected ? Colors.white : null,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onSelected: (_) =>
                                setModalState(() => profileId = p.id),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),

                      // Time Slot Presets + Custom Time Picker
                      Text(
                        'Dose Time (වේලාව තෝරන්න)',
                        style: GoogleFonts.notoSansSinhala(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.getTextSecondary(isDark),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _slotChip(
                            label: '🌅 Morning 8:00 AM',
                            selected: slot == 'morning',
                            btnColor: btnColor,
                            onTap: () => setModalState(() {
                              slot = 'morning';
                              selectedTime = const TimeOfDay(hour: 8, minute: 0);
                            }),
                          ),
                          _slotChip(
                            label: '☀️ Afternoon 1:00 PM',
                            selected: slot == 'afternoon',
                            btnColor: btnColor,
                            onTap: () => setModalState(() {
                              slot = 'afternoon';
                              selectedTime =
                                  const TimeOfDay(hour: 13, minute: 0);
                            }),
                          ),
                          _slotChip(
                            label: '🌙 Night 8:00 PM',
                            selected: slot == 'night',
                            btnColor: btnColor,
                            onTap: () => setModalState(() {
                              slot = 'night';
                              selectedTime =
                                  const TimeOfDay(hour: 20, minute: 0);
                            }),
                          ),
                          ActionChip(
                            avatar: Icon(Icons.access_time_rounded,
                                size: 16, color: btnColor),
                            label: Text(
                              'Custom: ${selectedTime.format(ctx)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: btnColor,
                              ),
                            ),
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: ctx,
                                initialTime: selectedTime,
                              );
                              if (picked != null) {
                                setModalState(() {
                                  selectedTime = picked;
                                  slot = picked.hour < 12
                                      ? 'morning'
                                      : (picked.hour < 17
                                          ? 'afternoon'
                                          : 'night');
                                });
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      TextField(
                        controller: noteController,
                        decoration: InputDecoration(
                          labelText:
                              'Dosage / Meal Note (උදා: 1 tablet • After meals)',
                          prefixIcon: const Icon(Icons.restaurant_rounded),
                          filled: true,
                          fillColor: AppTheme.getCard(isDark),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: btnColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: () async {
                            final name = nameController.text.trim();
                            if (name.isEmpty) return;

                            final now = DateTime.now();
                            final notifId = existing?.notificationId ??
                                (now.millisecondsSinceEpoch % 100000);
                            final reminder = DoseReminder(
                              id: existing?.id ??
                                  'rem_${now.millisecondsSinceEpoch}_$slot',
                              medicineName: name,
                              medicineId: linkedMedId,
                              profileId: profileId,
                              timeSlot: slot,
                              hour: selectedTime.hour,
                              minute: selectedTime.minute,
                              dosageNote: noteController.text.trim(),
                              isActive: existing?.isActive ?? true,
                              notificationId: notifId,
                              createdAt: existing?.createdAt ?? now,
                            );

                            await DatabaseService.insertReminder(reminder);
                            if (reminder.isActive) {
                              await NotificationService()
                                  .scheduleMedicineReminder(
                                id: notifId,
                                medicineName: reminder.medicineName,
                                doseTimeLabel:
                                    '${reminder.slotLabelEn} (${reminder.dosageNote})',
                                hour: reminder.hour,
                                minute: reminder.minute,
                              );
                            }

                            if (ctx.mounted) Navigator.pop(ctx, true);
                          },
                          icon: const Icon(Icons.check_circle_rounded),
                          label: Text(
                            existing == null
                                ? 'Save Reminder • මතක් කිරීම සුරකින්න'
                                : 'Update Reminder • යාවත්කාලීන කරන්න',
                            style: GoogleFonts.notoSansSinhala(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    noteController.dispose();

    if (saved == true) {
      await _loadData();
    }
  }

  Widget _slotChip({
    required String label,
    required bool selected,
    required Color btnColor,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      selected: selected,
      selectedColor: btnColor,
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : null,
        ),
      ),
      onSelected: (_) => onTap(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, _, _) => _buildRemindersScaffold(context),
    );
  }

  Widget _buildRemindersScaffold(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppTheme.getPrimary(isDark);
    final btnColor = AppTheme.getButtonColor(isDark);

    final totalToday = _todayDoses.length;
    final takenToday = _todayDoses.where((d) => d.isTakenToday).length;
    final progress = totalToday == 0 ? 0.0 : takenToday / totalToday;

    return Scaffold(
      backgroundColor: AppTheme.getBackground(isDark),
      appBar: AppBar(
        title: Text(
          LanguageService.isSinhala
              ? 'මාත්‍රා කාලසටහන සහ මතක් කිරීම්'
              : 'Dose Schedule & Reminders',
          style: (LanguageService.isSinhala
                  ? GoogleFonts.notoSansSinhala(fontWeight: FontWeight.w800)
                  : GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800))
              .copyWith(fontSize: 16.5),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: btnColor,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _openAddEditSheet(),
              icon: const Icon(Icons.add_alarm_rounded, size: 17),
              label: Text(
                LanguageService.isSinhala ? 'එක් කරන්න' : 'Add',
                style: const TextStyle(fontSize: 12.5),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Today's Adherence Hero Card (Light Blue + White + Purple gradient)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppTheme.getBlockGradient(isDark),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppTheme.getBorder(isDark), width: 1.2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.event_available_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              totalToday == 0
                                  ? 'No Active Doses Today'
                                  : (takenToday == totalToday
                                      ? 'All Today\'s Doses Complete!'
                                      : '$takenToday of $totalToday Doses Taken Today'),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.getTextPrimary(isDark),
                              ),
                            ),
                            Text(
                              totalToday == 0
                                  ? 'අද දිනට මාත්‍රා මතක් කිරීම් සකසා නැත'
                                  : 'අද මාත්‍රා $takenToday / $totalToday ලබාගෙන ඇත',
                              style: GoogleFonts.notoSansSinhala(
                                fontSize: 11.5,
                                color: primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: (takenToday == totalToday && totalToday > 0
                                  ? const Color(0xFF16A34A)
                                  : primary)
                              .withValues(alpha: isDark ? 0.24 : 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${(progress * 100).round()}%',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: takenToday == totalToday && totalToday > 0
                                ? const Color(0xFF16A34A)
                                : primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor:
                          primary.withValues(alpha: isDark ? 0.18 : 0.12),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        takenToday == totalToday && totalToday > 0
                            ? const Color(0xFF16A34A)
                            : btnColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Family Filter Bar
          SizedBox(
            height: 44,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    selected: _selectedProfileId == 'all',
                    selectedColor: btnColor,
                    label: Text(
                      'All Family (සියලු දෙනා)',
                      style: GoogleFonts.notoSansSinhala(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _selectedProfileId == 'all'
                            ? Colors.white
                            : AppTheme.getTextPrimary(isDark),
                      ),
                    ),
                    onSelected: (_) {
                      setState(() => _selectedProfileId = 'all');
                      _loadData();
                    },
                  ),
                ),
                ..._profiles.map((p) {
                  final selected = _selectedProfileId == p.id;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      selected: selected,
                      selectedColor: btnColor,
                      avatar: Icon(
                        p.icon,
                        size: 15,
                        color: selected ? Colors.white : p.color,
                      ),
                      label: Text(
                        p.nameEn,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? Colors.white
                              : AppTheme.getTextPrimary(isDark),
                        ),
                      ),
                      onSelected: (_) {
                        setState(() => _selectedProfileId = p.id);
                        _loadData();
                      },
                    ),
                  );
                }),
              ],
            ),
          ),

          // Tab Switcher
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.getRecessed(isDark),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.getBorder(isDark)),
              ),
              child: TabBar(
                controller: _tabController,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                indicator: BoxDecoration(
                  color: btnColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                labelColor: Colors.white,
                unselectedLabelColor: AppTheme.getTextSecondary(isDark),
                tabs: [
                  Tab(
                    child: Text(
                      'Today ($takenToday/$totalToday)',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Tab(
                    child: Text(
                      'Manage All (${_allReminders.length})',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildTodayChecklistTab(isDark),
                      _buildManageAllTab(isDark),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayChecklistTab(bool isDark) {
    if (_todayDoses.isEmpty) {
      return _buildEmptyState(
        isDark: isDark,
        title: 'No doses scheduled for today',
        subtitle:
            'Add a daily reminder for any medicine — ticking doses taken will also auto-update your pill inventory.',
      );
    }

    final morning = _todayDoses
        .where((d) => d.reminder.resolvedPeriodKey == 'morning')
        .toList();
    final afternoon = _todayDoses
        .where((d) => d.reminder.resolvedPeriodKey == 'afternoon')
        .toList();
    final night = _todayDoses
        .where((d) => d.reminder.resolvedPeriodKey == 'night')
        .toList();

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          if (morning.isNotEmpty)
            _buildPeriodGroup(
              titleEn: 'Morning Doses',
              titleSi: 'උදෑසන මාත්‍රා',
              icon: Icons.wb_sunny_rounded,
              accent: const Color(0xFFD97706),
              items: morning,
              isDark: isDark,
            ),
          if (afternoon.isNotEmpty)
            _buildPeriodGroup(
              titleEn: 'Afternoon Doses',
              titleSi: 'දහවල් මාත්‍රා',
              icon: Icons.light_mode_rounded,
              accent: const Color(0xFF0284C7),
              items: afternoon,
              isDark: isDark,
            ),
          if (night.isNotEmpty)
            _buildPeriodGroup(
              titleEn: 'Night Doses',
              titleSi: 'රාත්‍රී මාත්‍රා',
              icon: Icons.nights_stay_rounded,
              accent: const Color(0xFF7C3AED),
              items: night,
              isDark: isDark,
            ),
        ],
      ),
    );
  }

  Widget _buildPeriodGroup({
    required String titleEn,
    required String titleSi,
    required IconData icon,
    required Color accent,
    required List<TodayDoseItem> items,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: accent),
              const SizedBox(width: 6),
              Text(
                '$titleEn • $titleSi',
                style: GoogleFonts.notoSansSinhala(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.getTextPrimary(isDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...items.map((item) => _buildTodayDoseCard(item, isDark)),
        ],
      ),
    );
  }

  Widget _buildTodayDoseCard(TodayDoseItem item, bool isDark) {
    final rem = item.reminder;
    final profile = _resolveProfile(rem.profileId);
    final btnColor = AppTheme.getButtonColor(isDark);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        gradient: item.isTakenToday ? null : AppTheme.getBlockGradient(isDark),
        color: item.isTakenToday
            ? const Color(0xFF16A34A).withValues(alpha: isDark ? 0.16 : 0.08)
            : null,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: item.isTakenToday
              ? const Color(0xFF16A34A).withValues(alpha: 0.45)
              : AppTheme.getBorder(isDark),
          width: 1.2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _toggleDoseTaken(item),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: item.isTakenToday
                        ? const Color(0xFF16A34A)
                        : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: item.isTakenToday
                          ? const Color(0xFF16A34A)
                          : btnColor,
                      width: 2,
                    ),
                  ),
                  child: item.isTakenToday
                      ? const Icon(Icons.check_rounded,
                          size: 18, color: Colors.white)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rem.medicineName,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          decoration: item.isTakenToday
                              ? TextDecoration.lineThrough
                              : null,
                          color: AppTheme.getTextPrimary(isDark),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _tinyBadge(
                            rem.formattedTime,
                            btnColor,
                            isDark,
                          ),
                          _tinyBadge(
                            '${profile.nameEn} (${profile.nameSi})',
                            profile.color,
                            isDark,
                          ),
                          if (rem.dosageNote.isNotEmpty)
                            _tinyBadge(
                              rem.dosageNote,
                              const Color(0xFF7C3AED),
                              isDark,
                            ),
                          if (item.linkedRemainingPills != null)
                            _tinyBadge(
                              '${item.linkedRemainingPills} pills left',
                              item.linkedRemainingPills! <= 2
                                  ? const Color(0xFFE11D48)
                                  : const Color(0xFF0284C7),
                              isDark,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  item.isTakenToday ? 'Taken' : 'Take',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: item.isTakenToday
                        ? const Color(0xFF16A34A)
                        : btnColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildManageAllTab(bool isDark) {
    if (_allReminders.isEmpty) {
      return _buildEmptyState(
        isDark: isDark,
        title: 'No reminders saved yet',
        subtitle:
            'Tap "Add" above or set reminders from any scanned medicine or prescription.',
      );
    }

    final btnColor = AppTheme.getButtonColor(isDark);

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        itemCount: _allReminders.length,
        itemBuilder: (context, index) {
          final rem = _allReminders[index];
          final profile = _resolveProfile(rem.profileId);

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: AppTheme.getBlockGradient(isDark),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.getBorder(isDark), width: 1.2),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: btnColor.withValues(alpha: isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(rem.slotIcon, color: btnColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rem.medicineName,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: rem.isActive
                              ? AppTheme.getTextPrimary(isDark)
                              : AppTheme.getTextSecondary(isDark),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${rem.formattedTime} • ${rem.slotLabelEn} (${rem.slotLabelSi}) • ${profile.nameEn}',
                        style: GoogleFonts.notoSansSinhala(
                          fontSize: 11,
                          color: AppTheme.getTextSecondary(isDark),
                        ),
                      ),
                      if (rem.dosageNote.isNotEmpty)
                        Text(
                          rem.dosageNote,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.getPrimary(isDark),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
                Switch(
                  value: rem.isActive,
                  activeThumbColor: btnColor,
                  onChanged: (val) => _toggleReminderActive(rem, val),
                ),
                IconButton(
                  tooltip: 'Edit',
                  icon: Icon(Icons.edit_outlined, size: 19, color: btnColor),
                  onPressed: () => _openAddEditSheet(existing: rem),
                ),
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline_rounded,
                      size: 19, color: Color(0xFFE11D48)),
                  onPressed: () => _deleteReminder(rem),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState({
    required bool isDark,
    required String title,
    required String subtitle,
  }) {
    final btnColor = AppTheme.getButtonColor(isDark);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: AppTheme.getBlockGradient(isDark),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.getBorder(isDark)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: btnColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.alarm_on_rounded, color: btnColor, size: 34),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.getTextPrimary(isDark),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  color: AppTheme.getTextSecondary(isDark),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: btnColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => _openAddEditSheet(),
                icon: const Icon(Icons.add_alarm_rounded),
                label: const Text('Add First Reminder'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tinyBadge(String text, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        style: GoogleFonts.notoSansSinhala(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.white.withValues(alpha: 0.92) : color,
        ),
      ),
    );
  }
}
