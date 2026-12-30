// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'reorder_nodes_request.freezed.dart';
part 'reorder_nodes_request.g.dart';

/// Atomically reorder nodes within a day.
@Freezed()
class ReorderNodesRequest with _$ReorderNodesRequest {
  const factory ReorderNodesRequest({
    @JsonKey(name: 'node_ids')
    required List<String> nodeIds,
  }) = _ReorderNodesRequest;
  
  factory ReorderNodesRequest.fromJson(Map<String, Object?> json) => _$ReorderNodesRequestFromJson(json);
}
