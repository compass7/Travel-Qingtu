import 'dart:convert';

/// Pure Dart domain models for Screen 09/10 (Profile, Persistent Preferences, Quota & Inspirations).
class UserTravelPrefs {
  const UserTravelPrefs({
    this.defaultRhythm = '松弛慢游',
    this.defaultHabits = const [
      '不早起（10点后出发）',
      '顺路少折返',
      '避开网红排队',
    ],
    this.customHabits = const [],
    this.homeCity = '上海',
    this.budgetTier = '舒适品质',
    this.removedInspirationIds = const [],
  });

  factory UserTravelPrefs.fromJsonString(String? raw) {
    if (raw == null || raw.isEmpty) return const UserTravelPrefs();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const UserTravelPrefs();
      return UserTravelPrefs(
        defaultRhythm: decoded['defaultRhythm'] as String? ?? '松弛慢游',
        defaultHabits: (decoded['defaultHabits'] as List<dynamic>?)
                ?.whereType<String>()
                .toList(growable: false) ??
            const ['不早起（10点后出发）', '顺路少折返', '避开网红排队'],
        customHabits: (decoded['customHabits'] as List<dynamic>?)
                ?.whereType<String>()
                .toList(growable: false) ??
            const [],
        homeCity: decoded['homeCity'] as String? ?? '上海',
        budgetTier: decoded['budgetTier'] as String? ?? '舒适品质',
        removedInspirationIds: (decoded['removedInspirationIds'] as List<dynamic>?)
                ?.whereType<String>()
                .toList(growable: false) ??
            const [],
      );
    } on FormatException {
      return const UserTravelPrefs();
    }
  }

  factory UserTravelPrefs.fromWireJson(Map<String, dynamic>? json) {
    if (json == null) return const UserTravelPrefs();
    return UserTravelPrefs(
      defaultRhythm: json['default_rhythm'] as String? ?? '松弛慢游',
      defaultHabits: (json['default_habits'] as List<dynamic>?)
              ?.whereType<String>()
              .toList(growable: false) ??
          const ['不早起（10点后出发）', '顺路少折返', '避开网红排队'],
      customHabits: (json['custom_habits'] as List<dynamic>?)
              ?.whereType<String>()
              .toList(growable: false) ??
          const [],
      homeCity: json['home_city'] as String? ?? '上海',
      budgetTier: json['budget_tier'] as String? ?? '舒适品质',
    );
  }

  final String defaultRhythm;
  final List<String> defaultHabits;
  final List<String> customHabits;
  final String homeCity;
  final String budgetTier;
  final List<String> removedInspirationIds;

  List<String> get allAvailableHabits => [
        ...kAllTravelHabits,
        ...customHabits,
      ];

  List<SavedInspiration> get visibleInspirations => kDefaultInspirations
      .where((item) => !removedInspirationIds.contains(item.id))
      .toList(growable: false);

  Map<String, dynamic> toWireJson() => {
        'default_rhythm': defaultRhythm,
        'default_habits': defaultHabits,
        'custom_habits': customHabits,
        'home_city': homeCity,
        'budget_tier': budgetTier,
      };

  String toJsonString() => jsonEncode({
        'defaultRhythm': defaultRhythm,
        'defaultHabits': defaultHabits,
        'customHabits': customHabits,
        'homeCity': homeCity,
        'budgetTier': budgetTier,
        'removedInspirationIds': removedInspirationIds,
      });

  UserTravelPrefs copyWith({
    String? defaultRhythm,
    List<String>? defaultHabits,
    List<String>? customHabits,
    String? homeCity,
    String? budgetTier,
    List<String>? removedInspirationIds,
  }) {
    return UserTravelPrefs(
      defaultRhythm: defaultRhythm ?? this.defaultRhythm,
      defaultHabits: defaultHabits ?? this.defaultHabits,
      customHabits: customHabits ?? this.customHabits,
      homeCity: homeCity ?? this.homeCity,
      budgetTier: budgetTier ?? this.budgetTier,
      removedInspirationIds: removedInspirationIds ?? this.removedInspirationIds,
    );
  }
}

class SavedInspiration {
  const SavedInspiration({
    required this.id,
    required this.destination,
    required this.daysCount,
    required this.budget,
    required this.companions,
    required this.rhythm,
    required this.artKey,
    required this.tagline,
    required this.styles,
    this.templateKey,
    this.coverImageUrl,
    this.thumbImageUrl,
  });

  factory SavedInspiration.fromWireJson(Map<String, dynamic> json) {
    return SavedInspiration(
      id: json['id'] as String? ?? '',
      templateKey: json['template_key'] as String?,
      destination: json['destination'] as String? ?? '精选目的地',
      daysCount: (json['days_count'] as num?)?.toInt() ?? 3,
      budget: (json['budget'] as num?)?.toInt() ?? 0,
      companions: json['companions'] as String? ?? '情侣双人',
      rhythm: json['rhythm'] as String? ?? '松弛慢游',
      artKey: json['art_key'] as String? ?? 'custom',
      tagline: json['tagline'] as String? ?? '',
      styles: (json['styles'] as List<dynamic>?)
              ?.whereType<String>()
              .toList(growable: false) ??
          const [],
      coverImageUrl: json['cover_image_url'] as String?,
      thumbImageUrl: json['thumb_image_url'] as String?,
    );
  }

  final String id;
  final String? templateKey;
  final String destination;
  final int daysCount;
  final int budget;
  final String companions;
  final String rhythm;
  final String artKey;
  final String tagline;
  final List<String> styles;
  final String? coverImageUrl;
  final String? thumbImageUrl;

  Map<String, dynamic> toCreateWireJson() => {
        if (templateKey != null) 'template_key': templateKey,
        'destination': destination,
        'days_count': daysCount.clamp(1, 10),
        'budget': budget < 0 ? 0 : budget,
        'companions': companions,
        'rhythm': rhythm,
        'art_key': artKey,
        'tagline': tagline,
        'styles': styles,
        if (coverImageUrl != null) 'cover_image_url': coverImageUrl,
        if (thumbImageUrl != null) 'thumb_image_url': thumbImageUrl,
      };
}

class QuotaItemModel {
  const QuotaItemModel({
    required this.kind,
    required this.label,
    required this.used,
    required this.limit,
    required this.remaining,
  });

  factory QuotaItemModel.fromWireJson(Map<String, dynamic> json) {
    final limit = (json['limit'] as num?)?.toInt() ?? 1;
    final used = (json['used'] as num?)?.toInt() ?? 0;
    final remaining = (json['remaining'] as num?)?.toInt() ?? (limit - used);
    return QuotaItemModel(
      kind: json['kind'] as String? ?? 'generate',
      label: json['label'] as String? ?? 'AI 能力',
      used: used,
      limit: limit,
      remaining: remaining < 0 ? 0 : remaining,
    );
  }

  final String kind;
  final String label;
  final int used;
  final int limit;
  final int remaining;
}

class DailyQuotaSummary {
  const DailyQuotaSummary({
    required this.day,
    required this.items,
    this.resetAt,
  });

  factory DailyQuotaSummary.fromWireJson(Map<String, dynamic>? json) {
    if (json == null) return kDefaultQuotaSummary;
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final items = rawItems
        .whereType<Map<String, dynamic>>()
        .map(QuotaItemModel.fromWireJson)
        .toList(growable: false);
    if (items.isEmpty) return kDefaultQuotaSummary;
    return DailyQuotaSummary(
      day: json['day'] as String? ?? '',
      resetAt: json['reset_at'] as String?,
      items: items,
    );
  }

  final String day;
  final String? resetAt;
  final List<QuotaItemModel> items;

  QuotaItemModel? findKind(String kind) {
    for (final item in items) {
      if (item.kind == kind) return item;
    }
    return null;
  }
}

const kDefaultQuotaSummary = DailyQuotaSummary(
  day: '',
  items: [
    QuotaItemModel(kind: 'generate', label: 'AI 行程生成', used: 0, limit: 5, remaining: 5),
    QuotaItemModel(kind: 'ai_edit', label: 'AI 追问局部微调', used: 0, limit: 30, remaining: 30),
    QuotaItemModel(kind: 'asr', label: '实时语音识别（≤60秒）', used: 0, limit: 30, remaining: 30),
  ],
);

class ProfileAvatarPreset {
  const ProfileAvatarPreset({
    required this.id,
    required this.label,
    required this.startHex,
    required this.endHex,
  });

  final String id;
  final String label;
  final int startHex;
  final int endHex;
}

const kAvatarPresets = <ProfileAvatarPreset>[
  ProfileAvatarPreset(id: 'bird', label: '晴羽蓝', startHex: 0xFF60BBFA, endHex: 0xFF2894E6),
  ProfileAvatarPreset(id: 'ocean', label: '果冻海', startHex: 0xFF38BDF8, endHex: 0xFF0284C7),
  ProfileAvatarPreset(id: 'mint', label: '松弛绿', startHex: 0xFF46C2A8, endHex: 0xFF138A72),
  ProfileAvatarPreset(id: 'sunset', label: '落日杏', startHex: 0xFFF7B96B, endHex: 0xFFD9822B),
  ProfileAvatarPreset(id: 'lavender', label: '暮云紫', startHex: 0xFFA398F5, endHex: 0xFF6457C9),
  ProfileAvatarPreset(id: 'glacier', label: '深海蓝', startHex: 0xFF4A90E2, endHex: 0xFF156CB3),
];

const kHomeCityOptions = <String>['上海', '北京', '杭州', '深圳', '成都', '广州', '南京'];

const kBudgetTierOptions = <String>[
  '轻巧经济',
  '舒适品质',
  '精致轻奢',
  '奢享定制',
];

const kAllTravelHabits = <String>[
  '不早起（10点后出发）',
  '顺路少折返',
  '避开网红排队',
  '多留咖啡发呆时间',
];

const kDefaultInspirations = <SavedInspiration>[
  SavedInspiration(
    id: 'fav-okinawa',
    templateKey: 'fav-okinawa',
    destination: '日本 · 冲绳',
    daysCount: 4,
    budget: 8000,
    companions: '情侣双人',
    rhythm: '松弛慢游',
    artKey: 'custom',
    tagline: '果冻海边发呆、落日咖啡与阿古猪料理',
    styles: ['自然风光', '咖啡逛店', '地道美食'],
  ),
  SavedInspiration(
    id: 'fav-dali',
    templateKey: 'fav-dali',
    destination: '云南 · 大理',
    daysCount: 3,
    budget: 3800,
    companions: '好友结伴',
    rhythm: '松弛慢游',
    artKey: 'dali',
    tagline: '洱海骑行吹风、喜洲稻田咖啡与苍山脚下慢游',
    styles: ['自然风光', '摄影出片', '咖啡逛店'],
  ),
];
