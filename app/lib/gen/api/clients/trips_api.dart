// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/ai_edit_request.dart';
import '../models/ai_edit_response.dart';
import '../models/node_create_request.dart';
import '../models/node_patch_request.dart';
import '../models/reorder_nodes_request.dart';
import '../models/trip_detail_response.dart';
import '../models/trip_generate_request.dart';
import '../models/trip_generate_response.dart';
import '../models/trip_summary_response.dart';
import '../models/undo_request.dart';

part 'trips_api.g.dart';

@RestApi()
abstract class TripsApi {
  factory TripsApi(Dio dio, {String? baseUrl}) = _TripsApi;

  /// List active (non-deleted) trips for current user.
  ///
  /// Return active trips ordered by newest first.
  @GET('/v1/trips')
  Future<List<TripSummaryResponse>> listTrips();

  /// Submit confirmed intent to create an async trip generation job.
  ///
  /// Submit a confirmed travel intent with Idempotency-Key to start async generation.
  @POST('/v1/trips/generate')
  Future<TripGenerateResponse> generateTrip({
    @Header('Idempotency-Key') required String idempotencyKey,
    @Body() required TripGenerateRequest body,
  });

  /// Soft-delete a trip (restorable).
  ///
  /// Soft-delete a trip so the user can undo within 30 days.
  @DELETE('/v1/trips/{trip_id}')
  Future<void> deleteTrip({
    @Path('trip_id') required String tripId,
  });

  /// Get full trip detail including days and nodes.
  ///
  /// Return full trip detail including days and timeline nodes.
  @GET('/v1/trips/{trip_id}')
  Future<TripDetailResponse> getTrip({
    @Path('trip_id') required String tripId,
  });

  /// Apply incremental AI edits to a single day.
  ///
  /// Consume ai_edit quota and apply minimal-context AI incremental edits.
  @POST('/v1/trips/{trip_id}/ai-edit')
  Future<AiEditResponse> aiEditTrip({
    @Path('trip_id') required String tripId,
    @Header('If-Match') required String ifMatch,
    @Body() required AiEditRequest body,
  });

  /// Add a custom node to a day.
  ///
  /// Append a custom user node to the specified day.
  @POST('/v1/trips/{trip_id}/days/{day_num}/nodes')
  Future<TripDetailResponse> createNode({
    @Path('trip_id') required String tripId,
    @Path('day_num') required int dayNum,
    @Header('If-Match') required String ifMatch,
    @Body() required NodeCreateRequest body,
  });

  /// Reorder nodes within a day atomically.
  ///
  /// Reorder all nodes in a day atomically.
  @POST('/v1/trips/{trip_id}/days/{day_num}/reorder')
  Future<TripDetailResponse> reorderDayNodes({
    @Path('trip_id') required String tripId,
    @Path('day_num') required int dayNum,
    @Header('If-Match') required String ifMatch,
    @Body() required ReorderNodesRequest body,
  });

  /// Swap day nodes with alternative suggestions.
  ///
  /// Swap non-user-modified nodes in a day with alternative suggestions.
  @POST('/v1/trips/{trip_id}/days/{day_num}/shuffle')
  Future<TripDetailResponse> shuffleDay({
    @Path('trip_id') required String tripId,
    @Path('day_num') required int dayNum,
    @Header('If-Match') required String ifMatch,
  });

  /// Export trip as plain text.
  ///
  /// Export the full itinerary as UTF-8 plain text.
  @GET('/v1/trips/{trip_id}/export')
  Future<String> exportTrip({
    @Path('trip_id') required String tripId,
    @Query('format') String? format = 'text',
  });

  /// Delete a node from a day.
  ///
  /// Delete a node while keeping at least 1 node per day.
  @DELETE('/v1/trips/{trip_id}/nodes/{node_id}')
  Future<TripDetailResponse> deleteNode({
    @Path('trip_id') required String tripId,
    @Path('node_id') required String nodeId,
    @Header('If-Match') required String ifMatch,
  });

  /// Update node fields or swap with an alternative.
  ///
  /// Update a node's time/cost/note or swap with an alternative under If-Match.
  @PATCH('/v1/trips/{trip_id}/nodes/{node_id}')
  Future<TripDetailResponse> updateNode({
    @Path('trip_id') required String tripId,
    @Path('node_id') required String nodeId,
    @Header('If-Match') required String ifMatch,
    @Body() required NodePatchRequest body,
  });

  /// Undo soft-delete of a trip.
  ///
  /// Restore a previously soft-deleted trip.
  @POST('/v1/trips/{trip_id}/restore')
  Future<TripSummaryResponse> restoreTrip({
    @Path('trip_id') required String tripId,
  });

  /// Undo last AI edit using undo_token.
  ///
  /// Restore the pre-edit snapshot associated with undo_token.
  @POST('/v1/trips/{trip_id}/undo')
  Future<TripDetailResponse> undoTripEdit({
    @Path('trip_id') required String tripId,
    @Header('If-Match') required String ifMatch,
    @Body() required UndoRequest body,
  });
}
