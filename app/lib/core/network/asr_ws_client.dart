import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:web_socket_channel/web_socket_channel.dart';

/// Downstream frame emitted by WSS /v1/asr/stream (contracts/realtime-events.schema.json).
sealed class AsrServerFrame {
  const AsrServerFrame();
}

final class AsrPartialFrame extends AsrServerFrame {
  const AsrPartialFrame(this.text);
  final String text;
}

final class AsrFinalFrame extends AsrServerFrame {
  const AsrFinalFrame(this.text);
  final String text;
}

final class AsrErrorFrame extends AsrServerFrame {
  const AsrErrorFrame({required this.code, this.message});
  final String code;
  final String? message;
}

/// WebSocket streaming client forwarding PCM 16kHz/16bit/mono chunks purely in memory.
class AsrWsClient {
  AsrWsClient({required this.baseHttpUrl});

  final String baseHttpUrl;
  WebSocketChannel? _channel;
  Completer<void>? _finishedCompleter;

  Stream<AsrServerFrame> connect({required String accessToken}) {
    final wsBase = baseHttpUrl
        .replaceFirst('https://', 'wss://')
        .replaceFirst('http://', 'ws://');
    final uri = Uri.parse('$wsBase/v1/asr/stream?token=$accessToken');
    final channel = WebSocketChannel.connect(uri);
    _channel = channel;
    final doneCompleter = Completer<void>();
    _finishedCompleter = doneCompleter;

    void markDone() {
      if (!doneCompleter.isCompleted) {
        doneCompleter.complete();
      }
    }

    channel.sink.add(
      jsonEncode(<String, Object>{
        'type': 'start',
        'sample_rate': 16000,
        'format': 'pcm_s16le',
      }),
    );

    final controller = StreamController<AsrServerFrame>();
    channel.stream.listen(
      (raw) {
        if (raw is! String) {
          controller.add(const AsrErrorFrame(code: 'ASR_UNAVAILABLE', message: '语音数据解析失败'));
          return;
        }
        try {
          final map = jsonDecode(raw) as Map<String, dynamic>;
          final frame = switch (map['type']) {
            'partial' => AsrPartialFrame(map['text'] as String? ?? ''),
            'final' => AsrFinalFrame(map['text'] as String? ?? ''),
            _ => AsrErrorFrame(
                code: map['code'] as String? ?? 'ASR_UNAVAILABLE',
                message: map['message'] as String?,
              ),
          };
          controller.add(frame);
          if (frame is AsrFinalFrame || frame is AsrErrorFrame) {
            markDone();
          }
        } on Object {
          controller.add(const AsrErrorFrame(code: 'ASR_UNAVAILABLE', message: '语音数据解析失败'));
        }
      },
      onError: (Object err, StackTrace st) {
        markDone();
        if (!controller.isClosed) {
          controller.addError(err, st);
        }
      },
      onDone: () {
        markDone();
        if (!controller.isClosed) {
          unawaited(controller.close());
        }
      },
      cancelOnError: false,
    );

    return controller.stream;
  }

  void sendPcmChunk(Uint8List bytes) {
    final channel = _channel;
    if (channel == null || bytes.isEmpty) return;
    try {
      channel.sink.add(bytes);
    } on Object {
      // Ignore writes after socket closure.
    }
  }

  /// Sends stop frame and waits briefly for the server's final transcript before closing.
  Future<void> stopAndClose({bool waitForFinal = true}) async {
    final channel = _channel;
    final done = _finishedCompleter;
    if (channel == null) return;
    try {
      channel.sink.add(jsonEncode(const {'type': 'stop'}));
    } on Object {
      // Ignore send error if already closed.
    }
    if (waitForFinal && done != null && !done.isCompleted) {
      try {
        await done.future.timeout(const Duration(seconds: 3));
      } on TimeoutException {
        // Proceed to close cleanly if server does not emit final in time.
      }
    }
    try {
      await channel.sink.close();
    } on Object {
      // Ignore close errors.
    }
    _channel = null;
    _finishedCompleter = null;
  }
}
