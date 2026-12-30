// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'node_category.dart';

part 'node_alternative.freezed.dart';
part 'node_alternative.g.dart';

/// Alternative suggestion for a timeline node.
@Freezed()
class NodeAlternative with _$NodeAlternative {
  const factory NodeAlternative({
    required NodeCategory category,
    required String title,
    String? description,
    @JsonKey(name: 'duration_min')
    int? durationMin,
    @Default(0)
    int cost,
  }) = _NodeAlternative;
  
  factory NodeAlternative.fromJson(Map<String, Object?> json) => _$NodeAlternativeFromJson(json);
}
