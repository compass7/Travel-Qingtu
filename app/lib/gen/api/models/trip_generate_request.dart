// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'input_source.dart';

part 'trip_generate_request.freezed.dart';
part 'trip_generate_request.g.dart';

/// Confirmed travel intent submitted to POST /v1/trips/generate.
@Freezed()
class TripGenerateRequest with _$TripGenerateRequest {
  const factory TripGenerateRequest({
    required int budget,
    required String companions,
    @JsonKey(name: 'days_count')
    required int daysCount,
    required String destination,
    @JsonKey(name: 'input_source')
    required InputSource inputSource,
    required String rhythm,
    List<String>? constraints,
    @JsonKey(name: 'raw_input')
    String? rawInput,
    @JsonKey(name: 'start_date')
    DateTime? startDate,
    List<String>? styles,
  }) = _TripGenerateRequest;
  
  factory TripGenerateRequest.fromJson(Map<String, Object?> json) => _$TripGenerateRequestFromJson(json);
}
