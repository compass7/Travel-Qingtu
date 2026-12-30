// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'job_stage.dart';
import 'job_status.dart';

part 'generation_job_response.freezed.dart';
part 'generation_job_response.g.dart';

/// Job status payload returned by GET /v1/jobs/{job_id} and cancel.
@Freezed()
class GenerationJobResponse with _$GenerationJobResponse {
  const factory GenerationJobResponse({
    required String id,
    required JobStatus status,
    @JsonKey(name: 'trip_id')
    required String tripId,
    @JsonKey(name: 'completed_days')
    List<int>? completedDays,
    @JsonKey(name: 'error_code')
    String? errorCode,
    JobStage? stage,
  }) = _GenerationJobResponse;
  
  factory GenerationJobResponse.fromJson(Map<String, Object?> json) => _$GenerationJobResponseFromJson(json);
}
