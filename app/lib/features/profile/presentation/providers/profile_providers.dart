import 'dart:async';

import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/features/profile/data/profile_repository_impl.dart';
import 'package:qingtu_app/features/profile/domain/profile_models.dart';
import 'package:qingtu_app/features/profile/domain/profile_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'profile_providers.g.dart';

@riverpod
ProfileRepository profileRepository(Ref ref) {
  return ProfileRepositoryImpl(ref.watch(dioProvider));
}

/// Shared persistent user travel preferences synced with /v1/me/preferences and local storage.
@Riverpod(keepAlive: true)
class ProfilePrefs extends _$ProfilePrefs {
  @override
  UserTravelPrefs build() => const UserTravelPrefs();

  Future<void> hydrateFromStorage() async {
    try {
      final raw = await ref.read(tokenStorageProvider).readProfilePrefsJson();
      if (!ref.mounted) return;
      if (raw != null && raw.isNotEmpty) {
        state = UserTravelPrefs.fromJsonString(raw);
      }
    } on Object {
      // Keep default preferences if local storage is unavailable.
    }
    await hydrateFromCloud();
  }

  Future<void> hydrateFromCloud() async {
    try {
      final token = await ref.read(tokenStorageProvider).readAccessToken();
      if (token == null || token.isEmpty) return;
      final cloud = await ref.read(profileRepositoryProvider).fetchPreferences();
      if (!ref.mounted) return;
      state = cloud.copyWith(removedInspirationIds: state.removedInspirationIds);
      await ref.read(tokenStorageProvider).saveProfilePrefsJson(state.toJsonString());
    } on Object {
      // Keep cached/default preferences when offline or in unit tests.
    }
  }

  void _persist(UserTravelPrefs next, {bool syncCloud = true}) {
    state = next;
    unawaited(
      Future<void>(() async {
        try {
          await ref.read(tokenStorageProvider).saveProfilePrefsJson(next.toJsonString());
        } on Object {
          // Ignore local persistence error in test VM.
        }
        if (!syncCloud) return;
        try {
          final token = await ref.read(tokenStorageProvider).readAccessToken();
          if (token != null && token.isNotEmpty) {
            await ref.read(profileRepositoryProvider).savePreferences(next);
          }
        } on Object {
          // Keep optimistic local preference when offline.
        }
      }),
    );
  }

  void setRhythm(String rhythm) {
    _persist(state.copyWith(defaultRhythm: rhythm));
  }

  void toggleHabit(String habit) {
    final next = List<String>.of(state.defaultHabits);
    if (next.contains(habit)) {
      next.remove(habit);
    } else {
      next.add(habit);
    }
    _persist(state.copyWith(defaultHabits: List<String>.unmodifiable(next)));
  }

  void addCustomHabit(String rawHabit) {
    final habit = rawHabit.trim();
    if (habit.isEmpty) return;
    final custom = List<String>.of(state.customHabits);
    if (!state.allAvailableHabits.contains(habit)) {
      custom.add(habit);
    }
    final selected = List<String>.of(state.defaultHabits);
    if (!selected.contains(habit)) {
      selected.add(habit);
    }
    _persist(
      state.copyWith(
        customHabits: List<String>.unmodifiable(custom),
        defaultHabits: List<String>.unmodifiable(selected),
      ),
    );
  }

  void setHomeCity(String city) {
    _persist(state.copyWith(homeCity: city));
  }

  void setBudgetTier(String tier) {
    _persist(state.copyWith(budgetTier: tier));
  }

  void removeInspiration(String id) {
    if (state.removedInspirationIds.contains(id)) return;
    _persist(
      state.copyWith(
        removedInspirationIds: List<String>.unmodifiable([
          ...state.removedInspirationIds,
          id,
        ]),
      ),
      syncCloud: false,
    );
  }

  void restoreInspiration(String id) {
    final next = state.removedInspirationIds.where((e) => e != id).toList(growable: false);
    _persist(state.copyWith(removedInspirationIds: next), syncCloud: false);
  }

  void restoreAllInspirations() {
    _persist(state.copyWith(removedInspirationIds: const []), syncCloud: false);
  }

  void resetAll() {
    state = const UserTravelPrefs();
  }
}

/// Cloud-synced bookmarked travel inspirations (/v1/me/inspirations) with optimistic UX.
@Riverpod(keepAlive: true)
class SavedInspirations extends _$SavedInspirations {
  @override
  List<SavedInspiration> build() => kDefaultInspirations;

  Future<void> hydrateFromCloud() async {
    try {
      final token = await ref.read(tokenStorageProvider).readAccessToken();
      if (token == null || token.isEmpty) return;
      final items = await ref.read(profileRepositoryProvider).listInspirations();
      if (!ref.mounted) return;
      state = List<SavedInspiration>.unmodifiable(items);
    } on Object {
      // Keep local starter inspirations when offline or unauthenticated.
    }
  }

  bool isBookmarkedByKey(String templateKey) {
    return state.any((e) => e.templateKey == templateKey || e.id == templateKey);
  }

  Future<SavedInspiration> addInspiration(SavedInspiration draft) async {
    final existingIdx = state.indexWhere(
      (e) => draft.templateKey != null && e.templateKey == draft.templateKey,
    );
    if (existingIdx >= 0) {
      return state[existingIdx];
    }

    // Optimistic insert
    state = List<SavedInspiration>.unmodifiable([draft, ...state]);
    try {
      final token = await ref.read(tokenStorageProvider).readAccessToken();
      if (token != null && token.isNotEmpty) {
        final saved = await ref.read(profileRepositoryProvider).createInspiration(draft);
        if (!ref.mounted) return saved;
        state = List<SavedInspiration>.unmodifiable([
          saved,
          ...state.where((e) => e.id != draft.id && e.id != saved.id),
        ]);
        return saved;
      }
    } on Object {
      // Retain optimistic local bookmark if offline.
    }
    return draft;
  }

  Future<void> removeById(String id) async {
    final removed = state.where((e) => e.id == id).toList();
    if (removed.isEmpty) return;
    state = List<SavedInspiration>.unmodifiable(state.where((e) => e.id != id));
    try {
      final token = await ref.read(tokenStorageProvider).readAccessToken();
      if (token != null && token.isNotEmpty) {
        await ref.read(profileRepositoryProvider).deleteInspiration(id);
      }
    } on Object {
      // Keep optimistic removal locally even if backend ID was local-only.
    }
  }

  Future<void> restoreOne(SavedInspiration item) async {
    await addInspiration(item);
  }

  Future<void> restoreDefaults() async {
    try {
      final token = await ref.read(tokenStorageProvider).readAccessToken();
      if (token != null && token.isNotEmpty) {
        final items = await ref.read(profileRepositoryProvider).restoreDefaultInspirations();
        if (!ref.mounted) return;
        state = List<SavedInspiration>.unmodifiable(items);
        return;
      }
    } on Object {
      // Offline fallback restores starter list locally.
    }
    state = kDefaultInspirations;
  }

  void resetAll() {
    state = kDefaultInspirations;
  }
}

/// Real-time daily AI quota summary (/v1/me/quota) with safe offline fallback.
@riverpod
Future<DailyQuotaSummary> dailyQuotaSummary(Ref ref) async {
  try {
    final token = await ref.read(tokenStorageProvider).readAccessToken();
    if (token == null || token.isEmpty) return kDefaultQuotaSummary;
    return await ref.read(profileRepositoryProvider).fetchDailyQuota();
  } on Object {
    return kDefaultQuotaSummary;
  }
}
