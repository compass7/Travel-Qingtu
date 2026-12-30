// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'node_category.dart';

part 'node_create_request.freezed.dart';
part 'node_create_request.g.dart';

/// Add a custom node to a specific day.
@Freezed()
class NodeCreateRequest with _$NodeCreateRequest {
  const factory NodeCreateRequest({
    required NodeCategory category,
    @JsonKey(name: 'start_time')
    required String startTime,
    required String title,
    String? description,
    @JsonKey(name: 'duration_min')
    int? durationMin,
    String? note,
    @Default(0)
    int cost,
  }) = _NodeCreateRequest;
  
  factory NodeCreateRequest.fromJson(Map<String, Object?> json) => _$NodeCreateRequestFromJson(json);
}
