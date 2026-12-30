// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'refresh_token_request.freezed.dart';
part 'refresh_token_request.g.dart';

/// Rotate refresh token to obtain a new token pair.
@Freezed()
class RefreshTokenRequest with _$RefreshTokenRequest {
  const factory RefreshTokenRequest({
    @JsonKey(name: 'refresh_token')
    required String refreshToken,
  }) = _RefreshTokenRequest;
  
  factory RefreshTokenRequest.fromJson(Map<String, Object?> json) => _$RefreshTokenRequestFromJson(json);
}
