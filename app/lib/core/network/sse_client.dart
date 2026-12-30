import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

/// Parsed Server-Sent Event frame emitted by GET /v1/jobs/{job_id}/events.
class SseEvent {
  const SseEvent({
    required this.id,
    required this.event,
    required this.data,
  });

  final String id;
  final String event;
  final Map<String, dynamic> data;
}

/// Lightweight SSE client built directly on Dio `ResponseType.stream` with Last-Event-ID support.
class SseClient {
  SseClient(this._dio);

  final Dio _dio;

  Stream<SseEvent> subscribe({
    required String path,
    String? lastEventId,
    CancelToken? cancelToken,
  }) async* {
    final headers = <String, dynamic>{
      'Accept': 'text/event-stream',
      'Cache-Control': 'no-cache',
    };
    if (lastEventId != null && lastEventId.isNotEmpty) {
      headers['Last-Event-ID'] = lastEventId;
    }

    final response = await _dio.get<ResponseBody>(
      path,
      options: Options(
        responseType: ResponseType.stream,
        headers: headers,
      ),
      cancelToken: cancelToken,
    );

    final body = response.data;
    if (body == null) return;

    var currentId = '';
    var currentEvent = 'message';
    final dataLines = <String>[];

    final lines = body.stream
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter());

    await for (final line in lines) {
      if (line.isEmpty) {
        if (dataLines.isNotEmpty) {
          final rawJson = dataLines.join('\n');
          final decoded = jsonDecode(rawJson);
          if (decoded is Map<String, dynamic>) {
            yield SseEvent(id: currentId, event: currentEvent, data: decoded);
          }
          dataLines.clear();
          currentEvent = 'message';
        }
        continue;
      }
      if (line.startsWith('id:')) {
        currentId = line.substring(3).trim();
      } else if (line.startsWith('event:')) {
        currentEvent = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        dataLines.add(line.substring(5).trim());
      }
    }
  }
}
