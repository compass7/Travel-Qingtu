// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'ai_edit_request.freezed.dart';
part 'ai_edit_request.g.dart';

/// Natural language local edit instruction for a single day.
@Freezed()
class AiEditRequest with _$AiEditRequest {
  const factory AiEditRequest({
    @JsonKey(name: 'day_num')
    required int dayNum,
    required String instruction,
  }) = _AiEditRequest;
  
  factory AiEditRequest.fromJson(Map<String, Object?> json) => _$AiEditRequestFromJson(json);
}
