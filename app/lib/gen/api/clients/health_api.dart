// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/health_response.dart';

part 'health_api.g.dart';

@RestApi()
abstract class HealthApi {
  factory HealthApi(Dio dio, {String? baseUrl}) = _HealthApi;

  /// Liveness probe.
  ///
  /// Return 200 OK when the ASGI process is alive.
  @GET('/v1/healthz')
  Future<HealthResponse> healthz();

  /// Readiness probe (DB connectivity).
  ///
  /// Verify PostgreSQL connectivity before serving traffic.
  @GET('/v1/readyz')
  Future<HealthResponse> readyz();
}
