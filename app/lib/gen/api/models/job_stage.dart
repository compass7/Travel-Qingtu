// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

/// Pipeline stage values aligned with contracts/realtime-events.schema.json.
@JsonEnum()
enum JobStage {
  @JsonValue('outline')
  outline('outline'),
  @JsonValue('days')
  days('days'),
  @JsonValue('verify')
  verify('verify'),
  @JsonValue('transit')
  transit('transit'),
  @JsonValue('budget')
  budget('budget'),
  /// Default value for all unparsed values, allows backward compatibility when adding new values on the backend.
  $unknown(null);

  const JobStage(this.json);

  factory JobStage.fromJson(String json) => values.firstWhere(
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
  static List<JobStage> get $valuesDefined => values.where((value) => value != $unknown).toList();
}
