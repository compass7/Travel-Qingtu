// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'node_alternative.dart';
import 'node_category.dart';

part 'trip_node_response.freezed.dart';
part 'trip_node_response.g.dart';

/// Serialized timeline node returned inside TripDayResponse.
@Freezed()
class TripNodeResponse with _$TripNodeResponse {
  const factory TripNodeResponse({
    required NodeCategory category,
    required int cost,
    required String id,
    required int position,
    @JsonKey(name: 'start_time')
    required String startTime,
    required String title,
    @JsonKey(name: 'user_modified')
    required bool userModified,
    required bool verified,
    @JsonKey(name: 'transit_estimated')
    @Default(false)
    bool transitEstimated,
    List<NodeAlternative>? alternatives,
    String? area,
    String? description,
    @JsonKey(name: 'duration_min')
    int? durationMin,
    num? lat,
    num? lng,
    String? note,
    @JsonKey(name: 'poi_id')
    String? poiId,
    @JsonKey(name: 'transit_to_next')
    String? transitToNext,
  }) = _TripNodeResponse;
  
  factory TripNodeResponse.fromJson(Map<String, Object?> json) => _$TripNodeResponseFromJson(json);
}
