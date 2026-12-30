// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'undo_request.freezed.dart';
part 'undo_request.g.dart';

/// Request to undo the last AI edit using its persisted undo_token.
@Freezed()
class UndoRequest with _$UndoRequest {
  const factory UndoRequest({
    @JsonKey(name: 'undo_token')
    required String undoToken,
  }) = _UndoRequest;
  
  factory UndoRequest.fromJson(Map<String, Object?> json) => _$UndoRequestFromJson(json);
}
