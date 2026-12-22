import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_account.dart';

class AuthResult {
  final bool success;
  final String messageEn;
  final String messageSi;
  final UserAccount? user;

  const AuthResult({
    required this.success,
    required this.messageEn,
    required this.messageSi,
    this.user,
  });
}

/// Offline-first Local Authentication Service using SharedPreferences
/// with salted SHA-256 password hashing (works on Android, iOS & Web).
class AuthService {
  static const String _prefUsersKey = 'mediscan_registered_users_v1';
  static const String _prefSessionEmailKey = 'mediscan_active_session_email_v1';

  static final ValueNotifier<UserAccount?> currentUserNotifier =
      ValueNotifier<UserAccount?>(null);

  static UserAccount? get currentUser => currentUserNotifier.value;
  static bool get isLoggedIn => currentUserNotifier.value != null;

  /// Restore active user session on app startup
  static Future<UserAccount?> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final activeEmail = prefs.getString(_prefSessionEmailKey);
      if (activeEmail == null || activeEmail.isEmpty) {
        currentUserNotifier.value = null;
        return null;
      }

      final users = await _loadAllUsers(prefs);
      final matched = users.where(
        (u) => u.email.toLowerCase() == activeEmail.toLowerCase(),
      );
      if (matched.isNotEmpty) {
        currentUserNotifier.value = matched.first;
        return matched.first;
      }
      currentUserNotifier.value = null;
      return null;
    } catch (_) {
      currentUserNotifier.value = null;
      return null;
    }
  }

  /// Register a new user account and sign them in immediately
  static Future<AuthResult> register({
    required String fullName,
    required String email,
    required String password,
    String phone = '',
    String bloodGroup = '',
    String age = '',
  }) async {
    final cleanName = fullName.trim();
    final cleanEmail = email.trim().toLowerCase();

    if (cleanName.length < 2) {
      return const AuthResult(
        success: false,
        messageEn: 'Please enter your full name.',
        messageSi: 'කරුණාකර ඔබේ සම්පූර්ණ නම ඇතුළත් කරන්න.',
      );
    }

    if (!_isValidEmail(cleanEmail)) {
      return const AuthResult(
        success: false,
        messageEn: 'Please enter a valid email address.',
        messageSi: 'කරුණාකර වලංගු විද්‍යුත් තැපැල් ලිපිනයක් ඇතුළත් කරන්න.',
      );
    }

    if (password.length < 6) {
      return const AuthResult(
        success: false,
        messageEn: 'Password must be at least 6 characters long.',
        messageSi: 'මුරපදය අවම වශයෙන් අකුරු 6ක් වත් විය යුතුය.',
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final users = await _loadAllUsers(prefs);

    final exists = users.any((u) => u.email.toLowerCase() == cleanEmail);
    if (exists) {
      return const AuthResult(
        success: false,
        messageEn: 'An account with this email already exists. Please sign in.',
        messageSi: 'මෙම විද්‍යුත් තැපැල් ලිපිනයෙන් ගිණුමක් දැනටමත් ඇත. කරුණාකර පිවිසෙන්න.',
      );
    }

    final now = DateTime.now();
    final account = UserAccount(
      id: 'usr_${now.millisecondsSinceEpoch}',
      fullName: cleanName,
      email: cleanEmail,
      phone: phone.trim(),
      bloodGroup: bloodGroup.trim(),
      age: age.trim(),
      passwordHash: hashPassword(password, salt: cleanEmail),
      createdAt: now,
    );

    users.add(account);
    await _saveAllUsers(prefs, users);
    await prefs.setString(_prefSessionEmailKey, cleanEmail);
    currentUserNotifier.value = account;

    return AuthResult(
      success: true,
      messageEn: 'Account created successfully! Welcome to Medi Scan.',
      messageSi: 'ගිණුම සාර්ථකව සාදන ලදී! Medi Scan වෙත සාදරයෙන් පිළිගනිමු.',
      user: account,
    );
  }

  /// Sign in with registered email and password
  static Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    if (!_isValidEmail(cleanEmail)) {
      return const AuthResult(
        success: false,
        messageEn: 'Please enter a valid email address.',
        messageSi: 'කරුණාකර වලංගු විද්‍යුත් තැපැල් ලිපිනයක් ඇතුළත් කරන්න.',
      );
    }

    if (password.isEmpty) {
      return const AuthResult(
        success: false,
        messageEn: 'Please enter your password.',
        messageSi: 'කරුණාකර ඔබේ මුරපදය ඇතුළත් කරන්න.',
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final users = await _loadAllUsers(prefs);

    final matches = users.where((u) => u.email.toLowerCase() == cleanEmail);
    if (matches.isEmpty) {
      return const AuthResult(
        success: false,
        messageEn: 'No account found with this email. Please register first.',
        messageSi: 'මෙම විද්‍යුත් තැපැල් ලිපිනයෙන් ගිණුමක් හමු නොවීය. කරුණාකර පළමුව ලියාපදිංචි වන්න.',
      );
    }

    final account = matches.first;
    final expectedHash = hashPassword(password, salt: cleanEmail);
    if (account.passwordHash != expectedHash) {
      return const AuthResult(
        success: false,
        messageEn: 'Incorrect password. Please try again.',
        messageSi: 'වැරදි මුරපදයකි. කරුණාකර නැවත උත්සාහ කරන්න.',
      );
    }

    await prefs.setString(_prefSessionEmailKey, cleanEmail);
    currentUserNotifier.value = account;

    return AuthResult(
      success: true,
      messageEn: 'Welcome back, ${account.firstName}!',
      messageSi: 'නැවත සාදරයෙන් පිළිගනිමු, ${account.firstName}!',
      user: account,
    );
  }

  /// Update the currently signed-in user's personal profile details
  static Future<AuthResult> updateProfile({
    required String fullName,
    String? phone,
    String? bloodGroup,
    String? age,
  }) async {
    final current = currentUserNotifier.value;
    if (current == null) {
      return const AuthResult(
        success: false,
        messageEn: 'No active session.',
        messageSi: 'ක්‍රියාකාරී ගිණුමක් නොමැත.',
      );
    }

    final cleanName = fullName.trim();
    if (cleanName.length < 2) {
      return const AuthResult(
        success: false,
        messageEn: 'Name cannot be empty.',
        messageSi: 'නම හිස් විය නොහැක.',
      );
    }

    final updated = current.copyWith(
      fullName: cleanName,
      phone: phone?.trim() ?? current.phone,
      bloodGroup: bloodGroup?.trim() ?? current.bloodGroup,
      age: age?.trim() ?? current.age,
    );

    final prefs = await SharedPreferences.getInstance();
    final users = await _loadAllUsers(prefs);
    final idx = users.indexWhere(
      (u) => u.email.toLowerCase() == current.email.toLowerCase(),
    );
    if (idx != -1) {
      users[idx] = updated;
    } else {
      users.add(updated);
    }
    await _saveAllUsers(prefs, users);
    currentUserNotifier.value = updated;

    return AuthResult(
      success: true,
      messageEn: 'Account profile updated!',
      messageSi: 'ගිණුම් විස්තර යාවත්කාලීන කරන ලදී!',
      user: updated,
    );
  }

  /// Change the signed-in user's password after verifying current password
  static Future<AuthResult> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final current = currentUserNotifier.value;
    if (current == null) {
      return const AuthResult(
        success: false,
        messageEn: 'No active session.',
        messageSi: 'ක්‍රියාකාරී ගිණුමක් නොමැත.',
      );
    }

    final currentHash = hashPassword(currentPassword, salt: current.email);
    if (current.passwordHash != currentHash) {
      return const AuthResult(
        success: false,
        messageEn: 'Current password is incorrect.',
        messageSi: 'දැනට පවතින මුරපදය වැරදියි.',
      );
    }

    if (newPassword.length < 6) {
      return const AuthResult(
        success: false,
        messageEn: 'New password must be at least 6 characters.',
        messageSi: 'නව මුරපදය අවම වශයෙන් අකුරු 6ක් විය යුතුය.',
      );
    }

    final updated = current.copyWith(
      passwordHash: hashPassword(newPassword, salt: current.email),
    );

    final prefs = await SharedPreferences.getInstance();
    final users = await _loadAllUsers(prefs);
    final idx = users.indexWhere(
      (u) => u.email.toLowerCase() == current.email.toLowerCase(),
    );
    if (idx != -1) {
      users[idx] = updated;
    }
    await _saveAllUsers(prefs, users);
    currentUserNotifier.value = updated;

    return AuthResult(
      success: true,
      messageEn: 'Password updated successfully!',
      messageSi: 'මුරපදය සාර්ථකව වෙනස් කරන ලදී!',
      user: updated,
    );
  }

  /// Sign out and clear active session
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefSessionEmailKey);
    currentUserNotifier.value = null;
  }

  static bool _isValidEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
  }

  static Future<List<UserAccount>> _loadAllUsers(SharedPreferences prefs) async {
    final list = prefs.getStringList(_prefUsersKey) ?? [];
    final users = <UserAccount>[];
    for (final raw in list) {
      try {
        users.add(UserAccount.fromJsonString(raw));
      } catch (_) {}
    }
    return users;
  }

  static Future<void> _saveAllUsers(
    SharedPreferences prefs,
    List<UserAccount> users,
  ) async {
    await prefs.setStringList(
      _prefUsersKey,
      users.map((u) => u.toJsonString()).toList(),
    );
  }

  /// Pure-Dart SHA-256 salted hash so passwords are never persisted in plaintext
  static String hashPassword(String password, {required String salt}) {
    final input = utf8.encode('mediscan_v1::$salt::$password');
    return _sha256Hex(input);
  }

  static String _sha256Hex(List<int> bytes) {
    const k = <int>[
      0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
      0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
      0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
      0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
      0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
      0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
      0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
      0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
      0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
      0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
      0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
    ];

    int h0 = 0x6a09e667;
    int h1 = 0xbb67ae85;
    int h2 = 0x3c6ef372;
    int h3 = 0xa54ff53a;
    int h4 = 0x510e527f;
    int h5 = 0x9b05688c;
    int h6 = 0x1f83d9ab;
    int h7 = 0x5be0cd19;

    final bitLen = bytes.length * 8;
    final padded = List<int>.from(bytes)..add(0x80);
    while ((padded.length % 64) != 56) {
      padded.add(0);
    }
    for (int i = 7; i >= 0; i--) {
      padded.add((bitLen >> (i * 8)) & 0xff);
    }

    int rotr(int x, int n) => ((x & 0xffffffff) >> n) | ((x << (32 - n)) & 0xffffffff);

    final w = List<int>.filled(64, 0);
    for (int offset = 0; offset < padded.length; offset += 64) {
      for (int i = 0; i < 16; i++) {
        final j = offset + i * 4;
        w[i] = ((padded[j] << 24) |
                (padded[j + 1] << 16) |
                (padded[j + 2] << 8) |
                padded[j + 3]) &
            0xffffffff;
      }
      for (int i = 16; i < 64; i++) {
        final s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ ((w[i - 15] & 0xffffffff) >> 3);
        final s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ ((w[i - 2] & 0xffffffff) >> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
      }

      int a = h0, b = h1, c = h2, d = h3, e = h4, f = h5, g = h6, h = h7;

      for (int i = 0; i < 64; i++) {
        final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
        final ch = (e & f) ^ ((~e & 0xffffffff) & g);
        final temp1 = (h + s1 + ch + k[i] + w[i]) & 0xffffffff;
        final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xffffffff;

        h = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xffffffff;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xffffffff;
      }

      h0 = (h0 + a) & 0xffffffff;
      h1 = (h1 + b) & 0xffffffff;
      h2 = (h2 + c) & 0xffffffff;
      h3 = (h3 + d) & 0xffffffff;
      h4 = (h4 + e) & 0xffffffff;
      h5 = (h5 + f) & 0xffffffff;
      h6 = (h6 + g) & 0xffffffff;
      h7 = (h7 + h) & 0xffffffff;
    }

    final hashes = [h0, h1, h2, h3, h4, h5, h6, h7];
    return hashes.map((v) => v.toRadixString(16).padLeft(8, '0')).join();
  }
}
