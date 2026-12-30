// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'input_source.dart';
import 'trip_status.dart';

part 'trip_summary_response.freezed.dart';
part 'trip_summary_response.g.dart';

/// Summary card representation returned by GET /v1/trips and restore.
@Freezed()
class TripSummaryResponse with _$TripSummaryResponse {
  const factory TripSummaryResponse({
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
    @JsonKey(name: 'start_date')
    DateTime? startDate,
    String? tagline,
    @JsonKey(name: 'is_domestic')
    @Default(true)
    bool isDomestic,
    @JsonKey(name: 'total_cost')
    @Default(0)
    int totalCost,
  }) = _TripSummaryResponse;
  
  factory TripSummaryResponse.fromJson(Map<String, Object?> json) => _$TripSummaryResponseFromJson(json);
}
