// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/generation_job_response.dart';

part 'jobs_api.g.dart';

@RestApi()
abstract class JobsApi {
  factory JobsApi(Dio dio, {String? baseUrl}) = _JobsApi;

  /// Poll job status (SSE disconnect fallback).
  ///
  /// Return current job status and completed day numbers.
  @GET('/v1/jobs/{job_id}')
  Future<GenerationJobResponse> getJobStatus({
    @Path('job_id') required String jobId,
  });

  /// Cancel a running generation job.
  ///
  /// Cancel a running generation job.
  @POST('/v1/jobs/{job_id}/cancel')
  Future<GenerationJobResponse> cancelJob({
    @Path('job_id') required String jobId,
  });

  /// Stream generation progress via Server-Sent Events (SSE).
  ///
  /// Stream persisted SSE events starting after Last-Event-ID.
  @GET('/v1/jobs/{job_id}/events')
  Future<void> streamJobEvents({
    @Path('job_id') required String jobId,
    @Header('Last-Event-ID') String? lastEventId,
  });
}
