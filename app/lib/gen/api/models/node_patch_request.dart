// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'node_patch_request.freezed.dart';
part 'node_patch_request.g.dart';

/// Patch fields on a node or swap it with an alternative.
@Freezed()
class NodePatchRequest with _$NodePatchRequest {
  const factory NodePatchRequest({
    int? cost,
    String? note,
    @JsonKey(name: 'replace_with_alternative_index')
    int? replaceWithAlternativeIndex,
    @JsonKey(name: 'start_time')
    String? startTime,
  }) = _NodePatchRequest;
  
  factory NodePatchRequest.fromJson(Map<String, Object?> json) => _$NodePatchRequestFromJson(json);
}
