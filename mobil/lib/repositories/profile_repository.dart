import '../core/api_client.dart';
import '../models/user.dart';

class UserSettings {
  final bool wateringNotifEnabled;
  final bool dailyFactEnabled;
  final String? reminderTime;
  final String? timezone;

  const UserSettings({
    this.wateringNotifEnabled = true,
    this.dailyFactEnabled = true,
    this.reminderTime,
    this.timezone,
  });

  factory UserSettings.fromJson(Map<String, dynamic> j) => UserSettings(
        wateringNotifEnabled: j['watering_notif_enabled'] as bool? ?? true,
        dailyFactEnabled: j['daily_fact_enabled'] as bool? ?? true,
        reminderTime: j['reminder_time'],
        timezone: j['timezone'],
      );

  Map<String, dynamic> toJson() => {
        'watering_notif_enabled': wateringNotifEnabled,
        'daily_fact_enabled': dailyFactEnabled,
        if (reminderTime != null) 'reminder_time': reminderTime,
        if (timezone != null) 'timezone': timezone,
      };
}

class ProfileRepository {
  final ApiClient api;
  ProfileRepository(this.api);

  Future<User> me() async {
    final data = await api.get('/me');
    return User.fromJson(data as Map<String, dynamic>);
  }

  Future<User> updateMe({String? fullName, String? profilePhotoUrl}) async {
    final data = await api.patch('/me', body: {
      if (fullName != null) 'full_name': fullName,
      if (profilePhotoUrl != null) 'profile_photo_url': profilePhotoUrl,
    });
    return User.fromJson(data as Map<String, dynamic>);
  }

  Future<UserSettings> settings() async {
    final data = await api.get('/me/settings');
    return UserSettings.fromJson(data as Map<String, dynamic>);
  }

  Future<UserSettings> updateSettings(UserSettings s) async {
    final data = await api.patch('/me/settings', body: s.toJson());
    return UserSettings.fromJson(data as Map<String, dynamic>);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      api.post('/me/change-password', body: {
        'current_password': currentPassword,
        'new_password': newPassword,
      });

  Future<void> deleteAccount() => api.delete('/me');
}