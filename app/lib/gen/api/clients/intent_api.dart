// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/intent_parse_request.dart';
import '../models/intent_parse_response.dart';

part 'intent_api.g.dart';

@RestApi()
abstract class IntentApi {
  factory IntentApi(Dio dio, {String? baseUrl}) = _IntentApi;

  /// Extract structured travel intent from chat messages or voice transcript.
  ///
  /// Consume daily intent quota and parse structured travel intent.
  @POST('/v1/intent/parse')
  Future<IntentParseResponse> parseIntent({
    @Body() required IntentParseRequest body,
  });
}
