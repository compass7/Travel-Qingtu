// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'analytics_event.dart';

part 'event_batch_request.freezed.dart';
part 'event_batch_request.g.dart';

/// Batch analytics ingestion payload (1-100 events).
@Freezed()
class EventBatchRequest with _$EventBatchRequest {
  const factory EventBatchRequest({
    required List<AnalyticsEvent> events,
  }) = _EventBatchRequest;
  
  factory EventBatchRequest.fromJson(Map<String, Object?> json) => _$EventBatchRequestFromJson(json);
}
