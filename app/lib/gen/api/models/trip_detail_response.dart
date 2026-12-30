// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'input_source.dart';
import 'trip_day_response.dart';
import 'trip_status.dart';

part 'trip_detail_response.freezed.dart';
part 'trip_detail_response.g.dart';

/// Full itinerary response returned by GET /v1/trips/{trip_id}.
@Freezed()
class TripDetailResponse with _$TripDetailResponse {
  const factory TripDetailResponse({
    required int budget,
    required String companions,
    @JsonKey(name: 'created_at')
    required DateTime createdAt,
    @JsonKey(name: 'days_count')
    required int daysCount,
    required String destination,
    required String id,
    @JsonKey(name: 'input_source')
    required InputSource inputSource,
    required String rhythm,
    required TripStatus status,
    required int version,
    @JsonKey(name: 'is_domestic')
    @Default(true)
    bool isDomestic,
    @JsonKey(name: 'total_cost')
    @Default(0)
    int totalCost,
    List<String>? constraints,
    List<TripDayResponse>? days,
    @JsonKey(name: 'raw_input')
    String? rawInput,
    @JsonKey(name: 'start_date')
    DateTime? startDate,
    List<String>? styles,
    String? tagline,
  }) = _TripDetailResponse;
  
  factory TripDetailResponse.fromJson(Map<String, Object?> json) => _$TripDetailResponseFromJson(json);
}
