// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'device_auth_request.freezed.dart';
part 'device_auth_request.g.dart';

/// Register or login with anonymous device identifier.
@Freezed()
class DeviceAuthRequest with _$DeviceAuthRequest {
  const factory DeviceAuthRequest({
    @JsonKey(name: 'device_id')
    required String deviceId,
  }) = _DeviceAuthRequest;
  
  factory DeviceAuthRequest.fromJson(Map<String, Object?> json) => _$DeviceAuthRequestFromJson(json);
}
