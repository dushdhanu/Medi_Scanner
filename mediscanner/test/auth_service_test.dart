import 'package:flutter_test/flutter_test.dart';
import 'package:mediscanner/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AuthService.logout();
  });

  group('AuthService', () {
    test('registers user, signs in automatically, updates profile, changes password & logs out', () async {
      final reg = await AuthService.register(
        fullName: 'Kasun Perera',
        email: 'kasun@example.com',
        password: 'password123',
        phone: '0771234567',
        bloodGroup: 'O+',
      );

      expect(reg.success, isTrue);
      expect(AuthService.isLoggedIn, isTrue);
      expect(AuthService.currentUser?.initials, 'KP');
      expect(AuthService.currentUser?.bloodGroup, 'O+');

      // Duplicate registration fails cleanly
      final dup = await AuthService.register(
        fullName: 'Kasun Two',
        email: 'KASUN@example.com',
        password: 'password123',
      );
      expect(dup.success, isFalse);

      // Update profile
      final upd = await AuthService.updateProfile(
        fullName: 'Kasun Silva',
        age: '28',
      );
      expect(upd.success, isTrue);
      expect(AuthService.currentUser?.fullName, 'Kasun Silva');
      expect(AuthService.currentUser?.age, '28');

      // Change password
      final pwd = await AuthService.changePassword(
        currentPassword: 'password123',
        newPassword: 'newpassword99',
      );
      expect(pwd.success, isTrue);

      // Logout clears session
      await AuthService.logout();
      expect(AuthService.isLoggedIn, isFalse);

      // Old password fails
      final badLogin = await AuthService.login(
        email: 'kasun@example.com',
        password: 'password123',
      );
      expect(badLogin.success, isFalse);

      // New password succeeds
      final goodLogin = await AuthService.login(
        email: 'kasun@example.com',
        password: 'newpassword99',
      );
      expect(goodLogin.success, isTrue);
      expect(AuthService.currentUser?.fullName, 'Kasun Silva');
    });
  });
}
