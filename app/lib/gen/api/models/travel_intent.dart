// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'travel_intent.freezed.dart';
part 'travel_intent.g.dart';

/// Structured travel intent parsed from chat or voice transcript.
@Freezed()
class TravelIntent with _$TravelIntent {
  const factory TravelIntent({
    int? budget,
    String? companions,
    List<String>? constraints,
    @JsonKey(name: 'days_count')
    int? daysCount,
    String? destination,
    String? rhythm,
    @JsonKey(name: 'start_date')
    DateTime? startDate,
    List<String>? styles,
  }) = _TravelIntent;
  
  factory TravelIntent.fromJson(Map<String, Object?> json) => _$TravelIntentFromJson(json);
}
