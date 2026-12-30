// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'chat_message_role.dart';

part 'chat_message.freezed.dart';
part 'chat_message.g.dart';

/// Single message turn in multi-turn chat or voice transcript.
@Freezed()
class ChatMessage with _$ChatMessage {
  const factory ChatMessage({
    required String content,
    required ChatMessageRole role,
  }) = _ChatMessage;
  
  factory ChatMessage.fromJson(Map<String, Object?> json) => _$ChatMessageFromJson(json);
}
