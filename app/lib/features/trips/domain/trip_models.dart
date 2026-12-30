/// Pure Dart domain models for Trips (zero Flutter/Dio imports).
class NodeAlternativeModel {
  const NodeAlternativeModel({
    required this.title,
    required this.category,
    required this.cost,
    this.description,
    this.durationMin,
  });

  factory NodeAlternativeModel.fromJson(Map<String, dynamic> json) {
    return NodeAlternativeModel(
      title: json['title'] as String? ?? '',
      category: json['category'] as String? ?? 'sight',
      description: json['description'] as String?,
      durationMin: json['duration_min'] as int?,
      cost: json['cost'] as int? ?? 0,
    );
  }

  final String title;
  final String category;
  final String? description;
  final int? durationMin;
  final int cost;
}

class TripNodeModel {
  const TripNodeModel({
    required this.id,
    required this.position,
    required this.startTime,
    required this.category,
    required this.title,
    required this.cost,
    required this.verified,
    required this.userModified,
    this.area,
    this.description,
    this.durationMin,
    this.transitToNext,
    this.transitEstimated = false,
    this.note,
    this.lat,
    this.lng,
    this.alternatives = const [],
  });

  factory TripNodeModel.fromJson(Map<String, dynamic> json) {
    return TripNodeModel(
      id: json['id'] as String,
      position: json['position'] as int? ?? 0,
      startTime: json['start_time'] as String? ?? '10:00',
      category: json['category'] as String? ?? 'sight',
      title: json['title'] as String? ?? '',
      area: json['area'] as String?,
      description: json['description'] as String?,
      durationMin: json['duration_min'] as int?,
      cost: json['cost'] as int? ?? 0,
      transitToNext: json['transit_to_next'] as String?,
      transitEstimated: json['transit_estimated'] as bool? ?? false,
      note: json['note'] as String?,
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      verified: json['verified'] as bool? ?? false,
      userModified: json['user_modified'] as bool? ?? false,
      alternatives: (json['alternatives'] as List<dynamic>? ?? const [])
          .map((e) => NodeAlternativeModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final String id;
  final int position;
  final String startTime;
  final String category;
  final String title;
  final String? area;
  final String? description;
  final int? durationMin;
  final int cost;
  final String? transitToNext;
  final bool transitEstimated;
  final String? note;
  final double? lat;
  final double? lng;
  final bool verified;
  final bool userModified;
  final List<NodeAlternativeModel> alternatives;
}

class TripDayModel {
  const TripDayModel({
    required this.id,
    required this.dayNum,
    required this.title,
    required this.nodes,
    this.area,
    this.paceNote,
    this.distanceNote,
    this.status = 'ready',
  });

  factory TripDayModel.fromJson(Map<String, dynamic> json) {
    return TripDayModel(
      id: json['id'] as String,
      dayNum: json['day_num'] as int? ?? 1,
      title: json['title'] as String? ?? '',
      area: json['area'] as String?,
      paceNote: json['pace_note'] as String?,
      distanceNote: json['distance_note'] as String?,
      status: json['status'] as String? ?? 'ready',
      nodes: (json['nodes'] as List<dynamic>? ?? const [])
          .map((e) => TripNodeModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final String id;
  final int dayNum;
  final String title;
  final String? area;
  final String? paceNote;
  final String? distanceNote;
  final String status;
  final List<TripNodeModel> nodes;
}

class TripSummaryModel {
  const TripSummaryModel({
    required this.id,
    required this.destination,
    required this.daysCount,
    required this.companions,
    required this.rhythm,
    required this.budget,
    required this.totalCost,
    required this.inputSource,
    required this.status,
    required this.version,
    required this.createdAt,
    this.startDate,
    this.tagline,
    this.coverImageUrl,
    this.thumbImageUrl,
  });

  factory TripSummaryModel.fromJson(Map<String, dynamic> json) {
    return TripSummaryModel(
      id: json['id'] as String,
      destination: json['destination'] as String? ?? '',
      startDate: json['start_date'] as String?,
      daysCount: json['days_count'] as int? ?? 1,
      companions: json['companions'] as String? ?? '',
      rhythm: json['rhythm'] as String? ?? '',
      budget: json['budget'] as int? ?? 0,
      totalCost: json['total_cost'] as int? ?? 0,
      inputSource: json['input_source'] as String? ?? 'text',
      tagline: json['tagline'] as String?,
      coverImageUrl: json['cover_image_url'] as String?,
      thumbImageUrl: json['thumb_image_url'] as String?,
      status: json['status'] as String? ?? 'ready',
      version: json['version'] as int? ?? 1,
      createdAt: json['created_at'] as String? ?? '',
    );
  }

  final String id;
  final String destination;
  final String? startDate;
  final int daysCount;
  final String companions;
  final String rhythm;
  final int budget;
  final int totalCost;
  final String inputSource;
  final String? tagline;
  final String? coverImageUrl;
  final String? thumbImageUrl;
  final String status;
  final int version;
  final String createdAt;
}

class TripDetailModel extends TripSummaryModel {
  const TripDetailModel({
    required super.id,
    required super.destination,
    required super.daysCount,
    required super.companions,
    required super.rhythm,
    required super.budget,
    required super.totalCost,
    required super.inputSource,
    required super.status,
    required super.version,
    required super.createdAt,
    required this.days,
    super.startDate,
    super.tagline,
    super.coverImageUrl,
    super.thumbImageUrl,
    this.styles = const [],
    this.constraints = const [],
    this.rawInput,
  });

  factory TripDetailModel.fromJson(Map<String, dynamic> json) {
    return TripDetailModel(
      id: json['id'] as String,
      destination: json['destination'] as String? ?? '',
      startDate: json['start_date'] as String?,
      daysCount: json['days_count'] as int? ?? 1,
      companions: json['companions'] as String? ?? '',
      rhythm: json['rhythm'] as String? ?? '',
      budget: json['budget'] as int? ?? 0,
      totalCost: json['total_cost'] as int? ?? 0,
      inputSource: json['input_source'] as String? ?? 'text',
      tagline: json['tagline'] as String?,
      coverImageUrl: json['cover_image_url'] as String?,
      thumbImageUrl: json['thumb_image_url'] as String?,
      status: json['status'] as String? ?? 'ready',
      version: json['version'] as int? ?? 1,
      createdAt: json['created_at'] as String? ?? '',
      styles: (json['styles'] as List<dynamic>? ?? const []).cast<String>(),
      constraints: (json['constraints'] as List<dynamic>? ?? const []).cast<String>(),
      rawInput: json['raw_input'] as String?,
      days: (json['days'] as List<dynamic>? ?? const [])
          .map((e) => TripDayModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final List<String> styles;
  final List<String> constraints;
  final String? rawInput;
  final List<TripDayModel> days;

  Map<String, int> get categoryCostBreakdown {
    final map = {'stay': 0, 'food': 0, 'sight': 0, 'transit': 0};
    for (final day in days) {
      for (final node in day.nodes) {
        map[node.category] = (map[node.category] ?? 0) + node.cost;
      }
    }
    return map;
  }

  int get computedTotalCost =>
      days.fold(0, (sum, d) => sum + d.nodes.fold(0, (s, n) => s + n.cost));
}

class AiEditResultModel {
  const AiEditResultModel({
    required this.version,
    required this.undoToken,
    required this.day,
  });

  final int version;
  final String undoToken;
  final TripDayModel day;
}
