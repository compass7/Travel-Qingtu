import 'package:dio/dio.dart';

/// Standard QingTu backend error codes aligned with contracts/openapi.json.
enum AppErrorCode {
  quotaExceeded,
  intentIncomplete,
  versionConflict,
  llmTimeout,
  llmInvalidOutput,
  asrUnavailable,
  contentBlocked,
  unauthorized,
  notFound,
  validationError,
  networkError,
  internalError;

  static AppErrorCode fromWire(String? raw) {
    return switch (raw) {
      'QUOTA_EXCEEDED' => AppErrorCode.quotaExceeded,
      'INTENT_INCOMPLETE' => AppErrorCode.intentIncomplete,
      'VERSION_CONFLICT' => AppErrorCode.versionConflict,
      'LLM_TIMEOUT' => AppErrorCode.llmTimeout,
      'LLM_INVALID_OUTPUT' => AppErrorCode.llmInvalidOutput,
      'ASR_UNAVAILABLE' => AppErrorCode.asrUnavailable,
      'CONTENT_BLOCKED' => AppErrorCode.contentBlocked,
      'UNAUTHORIZED' => AppErrorCode.unauthorized,
      'NOT_FOUND' => AppErrorCode.notFound,
      'VALIDATION_ERROR' => AppErrorCode.validationError,
      _ => AppErrorCode.internalError,
    };
  }
}

/// Typed application error parsed from backend ErrorEnvelope or network layer.
class AppError implements Exception {
  const AppError({
    required this.code,
    required this.message,
    this.statusCode,
  });

  factory AppError.fromDio(DioException exc) {
    final statusCode = exc.response?.statusCode;
    final data = exc.response?.data;
    if (data is Map<String, dynamic>) {
      final errObj = data['error'];
      if (errObj is Map<String, dynamic>) {
        final code = AppErrorCode.fromWire(errObj['code'] as String?);
        final msg = errObj['message'] as String? ?? _defaultMessage(code);
        return AppError(code: code, message: msg, statusCode: statusCode);
      }
    }
    if (exc.type == DioExceptionType.connectionTimeout ||
        exc.type == DioExceptionType.receiveTimeout ||
        exc.type == DioExceptionType.connectionError) {
      return const AppError(
        code: AppErrorCode.networkError,
        message: '网络连接不稳定，请检查网络后重试',
      );
    }
    return AppError(
      code: AppErrorCode.internalError,
      message: '请求处理失败，请稍后重试',
      statusCode: statusCode,
    );
  }

  final AppErrorCode code;
  final String message;
  final int? statusCode;

  bool get isVersionConflict => code == AppErrorCode.versionConflict;
  bool get isQuotaExceeded => code == AppErrorCode.quotaExceeded;
  bool get isRetryable =>
      code == AppErrorCode.networkError ||
      code == AppErrorCode.llmTimeout ||
      code == AppErrorCode.llmInvalidOutput;

  static String _defaultMessage(AppErrorCode code) {
    return switch (code) {
      AppErrorCode.quotaExceeded => '今日额度已用完，请明日再来',
      AppErrorCode.intentIncomplete => '还缺少目的地或出行天数，请补充一下',
      AppErrorCode.versionConflict => '行程已更新，正在为你刷新最新内容',
      AppErrorCode.llmTimeout => 'AI 思考超时了，点击重试一下',
      AppErrorCode.llmInvalidOutput => 'AI 规划结果异常，点击重试一下',
      AppErrorCode.asrUnavailable => '语音服务暂不可用，可先切换到文字输入',
      AppErrorCode.contentBlocked => '内容包含不安全信息，请调整后再试',
      AppErrorCode.unauthorized => '登录状态已失效，请重新进入',
      AppErrorCode.notFound => '未找到相关内容',
      AppErrorCode.validationError => '输入参数有误，请检查后重试',
      AppErrorCode.networkError => '网络连接不稳定，请稍后重试',
      AppErrorCode.internalError => '服务开小差了，请稍后重试',
    };
  }

  @override
  String toString() => 'AppError($code, status=$statusCode): $message';
}
