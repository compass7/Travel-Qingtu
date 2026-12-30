// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

/// Semantic category for a timeline node.
@JsonEnum()
enum NodeCategory {
  @JsonValue('sight')
  sight('sight'),
  @JsonValue('food')
  food('food'),
  @JsonValue('transit')
  transit('transit'),
  @JsonValue('stay')
  stay('stay'),
  /// Default value for all unparsed values, allows backward compatibility when adding new values on the backend.
  $unknown(null);

  const NodeCategory(this.json);

  factory NodeCategory.fromJson(String json) => values.firstWhere(
        (e) => e.json == json,
        orElse: () => $unknown,
      );

  final String? json;
  String toJson() {
    final value = json;
    if (value == null) {
      throw StateError('Cannot convert enum value with null JSON representation to String. '
          'This usually happens for \$unknown or @JsonValue(null) entries.');
    }
    return value as String;
  }

  @override
  String toString() => json?.toString() ?? super.toString();
  /// Returns all defined enum values excluding the $unknown value.
  static List<NodeCategory> get $valuesDefined => values.where((value) => value != $unknown).toList();
}
