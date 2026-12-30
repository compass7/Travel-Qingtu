// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'trip_generate_response.freezed.dart';
part 'trip_generate_response.g.dart';

/// Accepted async generation job identifiers.
@Freezed()
class TripGenerateResponse with _$TripGenerateResponse {
  const factory TripGenerateResponse({
    @JsonKey(name: 'job_id')
    required String jobId,
    @JsonKey(name: 'trip_id')
    required String tripId,
  }) = _TripGenerateResponse;
  
  factory TripGenerateResponse.fromJson(Map<String, Object?> json) => _$TripGenerateResponseFromJson(json);
}
