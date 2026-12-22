import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/family_profile.dart';
import '../models/user_account.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import '../widgets/family_health_profile_sheet.dart';
import 'auth_screen.dart';
import 'history_screen.dart';
import 'reminders_screen.dart';

/// User Account Profile & Settings Screen
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  int _savedMedsCount = 0;
  int _activeRemindersCount = 0;
  int _allergyRulesCount = 0;

  static const List<String> _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'O+',
    'O-',
    'AB+',
    'AB-',
  ];

  @override
  void initState() {
    super.initState();
    _loadAccountStats();
  }

  Future<void> _loadAccountStats() async {
    try {
      final meds = await DatabaseService.getMedicineCount();
      final reminders = await DatabaseService.getAllReminders(onlyActive: true);
      final profiles = await FamilyProfile.getAllProfiles();
      final rules = profiles.fold<int>(0, (s, p) => s + p.healthGuardCount);

      if (mounted) {
        setState(() {
          _savedMedsCount = meds;
          _activeRemindersCount = reminders.length;
          _allergyRulesCount = rules;
        });
      }
    } catch (_) {}
  }

  Future<void> _showEditProfileDialog(UserAccount user) async {
    final nameCtrl = TextEditingController(text: user.fullName);
    final phoneCtrl = TextEditingController(text: user.phone);
    final ageCtrl = TextEditingController(text: user.age);
    String bloodGroup = user.bloodGroup;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final btnColor = AppTheme.getButtonColor(isDark);

    final updated = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: Text(
                'Edit Account • ගිණුම සංස්කරණය',
                style: GoogleFonts.notoSansSinhala(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: 'Full Name (සම්පූර්ණ නම)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Phone Number (දුරකථන අංකය)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: ageCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Age (වයස)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Blood Group (රුධිර වර්ගය)',
                      style: GoogleFonts.notoSansSinhala(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _bloodGroups.map((bg) {
                        final selected = bloodGroup == bg;
                        return ChoiceChip(
                          selected: selected,
                          selectedColor: btnColor,
                          label: Text(
                            bg,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: selected ? Colors.white : null,
                            ),
                          ),
                          onSelected: (val) =>
                              setDialogState(() => bloodGroup = val ? bg : ''),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: btnColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final res = await AuthService.updateProfile(
                      fullName: nameCtrl.text,
                      phone: phoneCtrl.text,
                      bloodGroup: bloodGroup,
                      age: ageCtrl.text,
                    );
                    if (ctx.mounted) {
                      Navigator.pop(ctx, res.success);
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    phoneCtrl.dispose();
    ageCtrl.dispose();

    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: btnColor,
          behavior: SnackBarBehavior.floating,
          content: const Text('Account details updated! • ගිණුම යාවත්කාලීනයි!'),
        ),
      );
    }
  }

  Future<void> _showChangePasswordDialog() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final btnColor = AppTheme.getButtonColor(isDark);
    String? err;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: Text(
                'Change Password • මුරපදය වෙනස් කරන්න',
                style: GoogleFonts.notoSansSinhala(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (err != null) ...[
                      Text(
                        err!,
                        style: const TextStyle(
                          color: Color(0xFFDC2626),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    TextField(
                      controller: currentCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Current Password',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: newCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'New Password (min 6 chars)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: confirmCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Confirm New Password',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: btnColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    if (newCtrl.text != confirmCtrl.text) {
                      setDialogState(
                        () => err = 'New passwords do not match.',
                      );
                      return;
                    }
                    final res = await AuthService.changePassword(
                      currentPassword: currentCtrl.text,
                      newPassword: newCtrl.text,
                    );
                    if (!res.success) {
                      setDialogState(() => err = res.messageEn);
                      return;
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: btnColor,
                          behavior: SnackBarBehavior.floating,
                          content: Text('${res.messageEn} • ${res.messageSi}'),
                        ),
                      );
                    }
                  },
                  child: const Text('Update'),
                ),
              ],
            );
          },
        );
      },
    );

    currentCtrl.dispose();
    newCtrl.dispose();
    confirmCtrl.dispose();
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Sign Out? • ගිණුමෙන් ඉවත් වන්නද?',
          style: GoogleFonts.notoSansSinhala(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          'Your saved medicines, reminders, and family profiles remain safe on this device.',
          style: GoogleFonts.plusJakartaSans(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await AuthService.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AuthScreen()),
        (route) => false,
      );
    }
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppTheme.getPrimary(isDark);
    final btnColor = AppTheme.getButtonColor(isDark);

    return Scaffold(
      backgroundColor: AppTheme.getBackground(isDark),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Account',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w800,
                fontSize: 16.5,
              ),
            ),
            Text(
              'මගේ Medi Scan ගිණුම',
              style: GoogleFonts.notoSansSinhala(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: primary,
              ),
            ),
          ],
        ),
      ),
      body: ValueListenableBuilder<UserAccount?>(
        valueListenable: AuthService.currentUserNotifier,
        builder: (context, user, _) {
          if (user == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.person_off_rounded, size: 52, color: primary),
                    const SizedBox(height: 12),
                    Text(
                      'Not signed in yet',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: btnColor,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const AuthScreen()),
                          (route) => false,
                        );
                      },
                      child: const Text('Sign In / Register'),
                    ),
                  ],
                ),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Profile Hero Card (Light Blue + White + Purple gradient)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: AppTheme.getBlockGradient(isDark),
                    borderRadius: BorderRadius.circular(24),
                    border:
                        Border.all(color: AppTheme.getBorder(isDark), width: 1.2),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF1D4ED8),
                                  Color(0xFF3B82F6),
                                  Color(0xFF93C5FD),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.85),
                                width: 2,
                              ),
                            ),
                            child: Text(
                              user.initials,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.fullName,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.getTextPrimary(isDark),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  user.email,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12.5,
                                    color: AppTheme.getTextSecondary(isDark),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    if (user.bloodGroup.isNotEmpty)
                                      _pillBadge(
                                        '🩸 ${user.bloodGroup}',
                                        const Color(0xFFE11D48),
                                        isDark,
                                      ),
                                    if (user.phone.isNotEmpty)
                                      _pillBadge(
                                        '📞 ${user.phone}',
                                        primary,
                                        isDark,
                                      ),
                                    if (user.age.isNotEmpty)
                                      _pillBadge(
                                        '🎂 ${user.age} yrs',
                                        const Color(0xFF7C3AED),
                                        isDark,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Member since ${_formatDate(user.createdAt)}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                color: AppTheme.getTextSecondary(isDark),
                              ),
                            ),
                          ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: btnColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 9),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => _showEditProfileDialog(user),
                            icon: const Icon(Icons.edit_rounded, size: 16),
                            label: const Text(
                              'Edit Profile',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Live Personal Health Metrics
                Row(
                  children: [
                    Expanded(
                      child: _metricBox(
                        icon: Icons.inventory_2_rounded,
                        value: '$_savedMedsCount',
                        label: 'Saved Meds',
                        color: primary,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _metricBox(
                        icon: Icons.alarm_on_rounded,
                        value: '$_activeRemindersCount',
                        label: 'Reminders',
                        color: const Color(0xFF0284C7),
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _metricBox(
                        icon: Icons.health_and_safety_rounded,
                        value: '$_allergyRulesCount',
                        label: 'Guard Rules',
                        color: const Color(0xFF7C3AED),
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // Account & Health Shortcuts
                Container(
                  decoration: BoxDecoration(
                    gradient: AppTheme.getBlockGradient(isDark),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.getBorder(isDark)),
                  ),
                  child: Column(
                    children: [
                      _menuTile(
                        icon: Icons.health_and_safety_rounded,
                        title: 'Allergy & Condition Guard',
                        subtitle: 'අසාත්මිකතා සහ රෝග ආරක්ෂක පැතිකඩ',
                        color: primary,
                        isDark: isDark,
                        onTap: () async {
                          await FamilyHealthProfileSheet.show(context);
                          _loadAccountStats();
                        },
                      ),
                      _divider(isDark),
                      _menuTile(
                        icon: Icons.alarm_on_rounded,
                        title: 'Dose Schedule & Reminders',
                        subtitle: 'අද ගත යුතු බෙහෙත් සහ මතක් කිරීම්',
                        color: primary,
                        isDark: isDark,
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const RemindersScreen(),
                            ),
                          );
                          _loadAccountStats();
                        },
                      ),
                      _divider(isDark),
                      _menuTile(
                        icon: Icons.inventory_2_rounded,
                        title: 'My Medicine Vault',
                        subtitle: 'සුරැකි ඖෂධ සහ PDF වාර්තා',
                        color: primary,
                        isDark: isDark,
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const HistoryScreen(),
                            ),
                          );
                          _loadAccountStats();
                        },
                      ),
                      _divider(isDark),
                      _menuTile(
                        icon: isDark
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                        title: isDark
                            ? 'Switch to Light Mode'
                            : 'Switch to Dark Mode',
                        subtitle: isDark
                            ? 'දීප්තිමත් මාදිලියට මාරු වන්න'
                            : 'අඳුරු මාදිලියට මාරු වන්න',
                        color: primary,
                        isDark: isDark,
                        onTap: () {
                          ThemeService.setThemeMode(
                            isDark ? ThemeMode.light : ThemeMode.dark,
                          );
                        },
                      ),
                      _divider(isDark),
                      _menuTile(
                        icon: Icons.lock_reset_rounded,
                        title: 'Change Password',
                        subtitle: 'ගිණුමේ මුරපදය වෙනස් කරන්න',
                        color: primary,
                        isDark: isDark,
                        onTap: _showChangePasswordDialog,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // Sign Out Button
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    side: const BorderSide(color: Color(0xFFDC2626), width: 1.4),
                    backgroundColor: const Color(0xFFDC2626)
                        .withValues(alpha: isDark ? 0.14 : 0.06),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _confirmLogout,
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(
                    'Sign Out • ගිණුමෙන් ඉවත් වන්න',
                    style: GoogleFonts.notoSansSinhala(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _pillBadge(String text, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.white.withValues(alpha: 0.92) : color,
        ),
      ),
    );
  }

  Widget _metricBox({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        gradient: AppTheme.getBlockGradient(isDark),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.getBorder(isDark)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppTheme.getTextPrimary(isDark),
            ),
          ),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.getTextSecondary(isDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.2 : 0.12),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: AppTheme.getTextPrimary(isDark),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.notoSansSinhala(
          fontSize: 11,
          color: AppTheme.getTextSecondary(isDark),
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: AppTheme.getTextSecondary(isDark),
      ),
      onTap: onTap,
    );
  }

  Widget _divider(bool isDark) {
    return Divider(
      height: 1,
      indent: 62,
      color: AppTheme.getBorder(isDark),
    );
  }
}
