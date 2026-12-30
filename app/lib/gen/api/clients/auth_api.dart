// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/device_auth_request.dart';
import '../models/refresh_token_request.dart';
import '../models/token_pair_response.dart';

part 'auth_api.g.dart';

@RestApi()
abstract class AuthApi {
  factory AuthApi(Dio dio, {String? baseUrl}) = _AuthApi;

  /// Register or login anonymous device account.
  ///
  /// Register or authenticate an anonymous device and issue JWT + refresh token.
  @POST('/v1/auth/device')
  Future<TokenPairResponse> authDevice({
    @Body() required DeviceAuthRequest body,
  });

  /// Rotate refresh token and issue new access token.
  ///
  /// Rotate refresh token and return a new token pair.
  @POST('/v1/auth/refresh')
  Future<TokenPairResponse> authRefresh({
    @Body() required RefreshTokenRequest body,
  });
}
