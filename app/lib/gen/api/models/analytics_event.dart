// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'analytics_event.freezed.dart';
part 'analytics_event.g.dart';

/// Single client analytics event.
@Freezed()
class AnalyticsEvent with _$AnalyticsEvent {
  const factory AnalyticsEvent({
    required String name,
    dynamic props,
  }) = _AnalyticsEvent;
  
  factory AnalyticsEvent.fromJson(Map<String, Object?> json) => _$AnalyticsEventFromJson(json);
}
