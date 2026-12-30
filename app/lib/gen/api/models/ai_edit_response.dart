// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'trip_day_response.dart';

part 'ai_edit_response.freezed.dart';
part 'ai_edit_response.g.dart';

/// Result of applying incremental AI edits to one day.
@Freezed()
class AiEditResponse with _$AiEditResponse {
  const factory AiEditResponse({
    required TripDayResponse day,
    @JsonKey(name: 'undo_token')
    required String undoToken,
    required int version,
  }) = _AiEditResponse;
  
  factory AiEditResponse.fromJson(Map<String, Object?> json) => _$AiEditResponseFromJson(json);
}
