import 'package:qingtu_app/features/profile/domain/profile_models.dart';

/// Pure domain repository contract for user preferences, daily quota, and saved inspirations.
abstract interface class ProfileRepository {
  Future<UserTravelPrefs> fetchPreferences();

  Future<UserTravelPrefs> savePreferences(UserTravelPrefs prefs);

  Future<DailyQuotaSummary> fetchDailyQuota();

  Future<List<SavedInspiration>> listInspirations();

  Future<SavedInspiration> createInspiration(SavedInspiration inspiration);

  Future<void> deleteInspiration(String id);

  Future<List<SavedInspiration>> restoreDefaultInspirations();
}
