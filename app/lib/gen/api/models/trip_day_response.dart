// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'trip_node_response.dart';

part 'trip_day_response.freezed.dart';
part 'trip_day_response.g.dart';

/// Serialized single day schedule inside TripDetailResponse.
@Freezed()
class TripDayResponse with _$TripDayResponse {
  const factory TripDayResponse({
    @JsonKey(name: 'day_num')
    required int dayNum,
    required String id,
    required String title,
    @Default('ready')
    String status,
    String? area,
    @JsonKey(name: 'distance_note')
    String? distanceNote,
    List<TripNodeResponse>? nodes,
    @JsonKey(name: 'pace_note')
    String? paceNote,
  }) = _TripDayResponse;
  
  factory TripDayResponse.fromJson(Map<String, Object?> json) => _$TripDayResponseFromJson(json);
}
