// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'chat_message.dart';

part 'intent_parse_request.freezed.dart';
part 'intent_parse_request.g.dart';

/// Request body for POST /v1/intent/parse.
@Freezed()
class IntentParseRequest with _$IntentParseRequest {
  const factory IntentParseRequest({
    required List<ChatMessage> messages,
  }) = _IntentParseRequest;
  
  factory IntentParseRequest.fromJson(Map<String, Object?> json) => _$IntentParseRequestFromJson(json);
}
