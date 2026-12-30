// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'token_pair_response.freezed.dart';
part 'token_pair_response.g.dart';

/// Issued JWT access token and rotatable refresh token.
@Freezed()
class TokenPairResponse with _$TokenPairResponse {
  const factory TokenPairResponse({
    @JsonKey(name: 'access_token')
    required String accessToken,
    @JsonKey(name: 'expires_in')
    required int expiresIn,
    @JsonKey(name: 'refresh_token')
    required String refreshToken,
    @JsonKey(name: 'user_id')
    required String userId,
  }) = _TokenPairResponse;
  
  factory TokenPairResponse.fromJson(Map<String, Object?> json) => _$TokenPairResponseFromJson(json);
}
