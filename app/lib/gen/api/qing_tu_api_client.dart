// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';

import 'clients/auth_api.dart';
import 'clients/events_api.dart';
import 'clients/health_api.dart';
import 'clients/intent_api.dart';
import 'clients/jobs_api.dart';
import 'clients/me_api.dart';
import 'clients/trips_api.dart';

/// QingTu (晴途) API `v0.1.0`
class QingTuApiClient {
  QingTuApiClient(
    Dio dio, {
    String? baseUrl,
  })  : _dio = dio,
        _baseUrl = baseUrl;

  final Dio _dio;
  final String? _baseUrl;

  static String get version => '0.1.0';

  AuthApi? _auth;
  EventsApi? _events;
  HealthApi? _health;
  IntentApi? _intent;
  JobsApi? _jobs;
  MeApi? _me;
  TripsApi? _trips;

  AuthApi get auth => _auth ??= AuthApi(_dio, baseUrl: _baseUrl);

  EventsApi get events => _events ??= EventsApi(_dio, baseUrl: _baseUrl);

  HealthApi get health => _health ??= HealthApi(_dio, baseUrl: _baseUrl);

  IntentApi get intent => _intent ??= IntentApi(_dio, baseUrl: _baseUrl);

  JobsApi get jobs => _jobs ??= JobsApi(_dio, baseUrl: _baseUrl);

  MeApi get me => _me ??= MeApi(_dio, baseUrl: _baseUrl);

  TripsApi get trips => _trips ??= TripsApi(_dio, baseUrl: _baseUrl);
}
