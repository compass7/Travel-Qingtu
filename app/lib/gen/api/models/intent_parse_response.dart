// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'travel_intent.dart';

part 'intent_parse_response.freezed.dart';
part 'intent_parse_response.g.dart';

/// Structured travel intent, missing required fields, and follow-up question.
@Freezed()
class IntentParseResponse with _$IntentParseResponse {
  const factory IntentParseResponse({
    required TravelIntent intent,
    @JsonKey(name: 'follow_up')
    String? followUp,
    List<String>? missing,
  }) = _IntentParseResponse;
  
  factory IntentParseResponse.fromJson(Map<String, Object?> json) => _$IntentParseResponseFromJson(json);
}
