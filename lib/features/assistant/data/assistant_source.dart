import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_stream.dart';

abstract class AssistantSource {
  /// One turn: [message] is the visitor's new text (empty when [event] is the turn), [history] what was said before
  /// it, [replyTo] the option of the assistant's question the visitor tapped, [event] the start-point QR they sent.
  Future<AssistantReply> chat(
    String message, {
    List<AssistantTurn> history = const [],
    String? conversationId,
    AssistantContext context = const AssistantContext(),
    AssistantReplyTo? replyTo,
    AssistantEvent? event,
  });

  /// The visitor's earlier conversations, the latest first.
  Future<List<AssistantConversationSummary>> conversations({int limit = 20});

  /// One earlier conversation with its messages.
  Future<AssistantConversation> conversation(String conversationId);

  /// The visitor's thumbs up / down on one answer; null [feedback] takes it back.
  Future<void> sendFeedback(
    String conversationId,
    String messageId,
    AssistantFeedback? feedback,
  ) => throw UnsupportedError('Rating answers is not supported.');

  Future<List<Map<String, dynamic>>> visitedPlaces({
    String? buildingId,
    int limit = 5,
  }) => throw UnsupportedError('Visited places are not supported.');

  Future<Map<String, dynamic>> nearest(
    String buildingId,
    Map<String, dynamic> request,
  ) => throw UnsupportedError('Nearest-place lookup is not supported.');

  Future<Map<String, dynamic>> costs(
    String buildingId,
    Map<String, dynamic> request,
  ) => throw UnsupportedError('Cost lookup is not supported.');
}

abstract interface class AssistantStreamSource {
  Stream<AssistantStreamEvent> chatStream(
    String message, {
    List<AssistantTurn> history = const [],
    String? conversationId,
    AssistantContext context = const AssistantContext(),
    AssistantReplyTo? replyTo,
    AssistantEvent? event,
  });
}

class ApiAssistantSource implements AssistantSource, AssistantStreamSource {
  const ApiAssistantSource(this._dio, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final Dio _dio;
  final DateTime Function() _now;

  static const _path = '/api/v1/assistant/chat';
  static const _streamPath = '/api/v1/assistant/chat/stream';
  static const _quiet = Duration(seconds: 40);

  // The server stops after 20 seconds of model and tool calls; leave room for the network on top.
  static const _patience = Duration(seconds: 50);
  static const _maxHistory = 20;

  @override
  Future<AssistantReply> chat(
    String message, {
    List<AssistantTurn> history = const [],
    String? conversationId,
    AssistantContext context = const AssistantContext(),
    AssistantReplyTo? replyTo,
    AssistantEvent? event,
  }) async {
    try {
      final response = await _dio.post<Object?>(
        _path,
        data: _body(message, history, conversationId, context, replyTo, event),
        options: Options(receiveTimeout: _patience, sendTimeout: _patience),
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] == false) {
        throw const ServerException('Trợ lý chưa trả lời được lúc này.');
      }
      final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
      if (data == null) {
        throw const ServerException(
          'Câu trả lời của trợ lý không đúng định dạng.',
        );
      }
      return AssistantReply.fromJson(data);
    } on DioException catch (error) {
      throw _failure(error.response?.data, error.response?.statusCode);
    }
  }

  @override
  Stream<AssistantStreamEvent> chatStream(
    String message, {
    List<AssistantTurn> history = const [],
    String? conversationId,
    AssistantContext context = const AssistantContext(),
    AssistantReplyTo? replyTo,
    AssistantEvent? event,
  }) async* {
    Future<AssistantReply> plain() => chat(
      message,
      history: history,
      conversationId: conversationId,
      context: context,
      replyTo: replyTo,
      event: event,
    );
    final ResponseBody body;
    try {
      final response = await _dio.post<ResponseBody>(
        _streamPath,
        data: _body(message, history, conversationId, context, replyTo, event),
        options: Options(
          responseType: ResponseType.stream,
          headers: {'Accept': 'text/event-stream, application/json'},
          receiveTimeout: _quiet,
          sendTimeout: _patience,
        ),
      );
      body = response.data!;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 404 ||
          status == 405 ||
          error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout) {
        yield AssistantStreamDone(await plain());
        return;
      }
      throw _failure(await _readError(error.response?.data), status);
    }
    try {
      await for (final update in assistantEvents(parseSse(body.stream))) {
        yield update;
      }
    } on AssistantStreamFailure {
      throw const ServerException('Trợ lý chưa trả lời được. Bạn thử lại nhé.');
    } on DioException {
      throw const ServerException(
        'Chưa nhận được phản hồi. Bạn thử gửi lại nhé.',
      );
    }
  }

  Map<String, Object?> _body(
    String message,
    List<AssistantTurn> history,
    String? conversationId,
    AssistantContext context,
    AssistantReplyTo? replyTo,
    AssistantEvent? event,
  ) {
    final recent = history.length > _maxHistory
        ? history.sublist(history.length - _maxHistory)
        : history;
    return {
      'conversationId': ?conversationId,
      'message': message,
      'history': [for (final turn in recent) turn.toJson()],
      'context': {
        'buildingId': ?context.buildingId,
        'floorId': ?context.floorId,
        'routeMode': ?context.routeMode,
        if (context.location?.usable == true)
          'location': context.location!.toJson(),
        'localTime': localTime(_now()),
        if (context.capabilities.isNotEmpty)
          'capabilities': context.capabilities,
      },
      'replyTo': ?replyTo?.toJson(),
      'event': ?event?.toJson(),
    };
  }

  static Future<Object?> _readError(Object? data) async {
    if (data is! ResponseBody) return data;
    try {
      return jsonDecode(await utf8.decoder.bind(data.stream).join());
    } on Object {
      return null;
    }
  }

  static AppException _failure(Object? data, int? status) {
    final failure = ApiErrorResponseMapper.toException(
      data,
      statusCode: status,
      fallbackMessage: 'Trợ lý chưa trả lời được. Bạn thử lại nhé.',
    );
    // The backend's daily limit of the visitor's chat (never named in tokens to the visitor).
    if (failure is RateLimitedException && failure.reason == dailyLimitReason) {
      return RateLimitedException(
        retryAfterSeconds: failure.retryAfterSeconds,
        reason: failure.reason,
        message: dailyLimitMessage,
      );
    }
    return failure;
  }

  static const dailyLimitReason = 'CHAT_TOKENS_PER_DAY';
  static const dailyLimitMessage =
      'Bạn đã dùng hết lượt hỏi trợ lý hôm nay. Trợ lý mở lại lúc 0 giờ, '
      'trong lúc chờ bạn vẫn dùng được tìm kiếm.';

  @override
  Future<List<AssistantConversationSummary>> conversations({
    int limit = 20,
  }) async {
    final data = await _get('$_conversations?limit=$limit');
    return [
      if (data is List)
        for (final item in data) ?AssistantConversationSummary.fromJson(item),
    ];
  }

  @override
  Future<AssistantConversation> conversation(String conversationId) async {
    final data = await _get(
      '$_conversations/${Uri.encodeComponent(conversationId)}',
    );
    final conversation = AssistantConversation.fromJson(data);
    if (conversation == null) {
      throw const ServerException('Cuộc trò chuyện không đúng định dạng.');
    }
    return conversation;
  }

  @override
  Future<List<Map<String, dynamic>>> visitedPlaces({
    String? buildingId,
    int limit = 5,
  }) async {
    final data = await _get(
      '/api/v1/assistant/me/visited-places',
      queryParameters: {'buildingId': ?buildingId, 'limit': limit},
    );
    final list = data is List ? data : const [];
    return [
      for (final item in list)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  @override
  Future<Map<String, dynamic>> nearest(
    String buildingId,
    Map<String, dynamic> request,
  ) => _postMap(
    '/api/v1/assistant/buildings/${Uri.encodeComponent(buildingId)}/nearest',
    request,
  );

  @override
  Future<Map<String, dynamic>> costs(
    String buildingId,
    Map<String, dynamic> request,
  ) => _postMap(
    '/api/v1/assistant/buildings/${Uri.encodeComponent(buildingId)}/costs',
    request,
  );

  static const _conversations = '/api/v1/assistant/conversations';

  @override
  Future<void> sendFeedback(
    String conversationId,
    String messageId,
    AssistantFeedback? feedback,
  ) async {
    final comment = feedback?.comment?.trim();
    try {
      final response = await _dio.put<Object?>(
        '$_conversations/${Uri.encodeComponent(conversationId)}'
        '/messages/${Uri.encodeComponent(messageId)}/feedback',
        data: {
          'rating': feedback?.rating.code ?? 'NONE',
          if (comment != null && comment.isNotEmpty) 'comment': comment,
        },
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] == false) {
        throw const ServerException('Chưa gửi được đánh giá.');
      }
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Chưa gửi được đánh giá.',
      );
    }
  }

  Future<Object?> _get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        path,
        queryParameters: queryParameters,
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] == false) {
        throw const ServerException('Chưa tải được cuộc trò chuyện.');
      }
      return body?['data'];
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Chưa tải được cuộc trò chuyện. Bạn thử lại nhé.',
      );
    }
  }

  Future<Map<String, dynamic>> _postMap(
    String path,
    Map<String, dynamic> request,
  ) async {
    try {
      final response = await _dio.post<Object?>(path, data: request);
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
      if (body?['success'] == false || data == null) {
        throw const ServerException('Dữ liệu trợ lý không đúng định dạng.');
      }
      return data;
    } on DioException catch (error) {
      throw ApiErrorResponseMapper.toException(
        error.response?.data,
        statusCode: error.response?.statusCode,
        fallbackMessage: 'Trợ lý chưa tính được kết quả. Bạn thử lại nhé.',
      );
    }
  }

  /// ISO-8601 with the offset, so the server reads "now" in the visitor's own time zone.
  static String localTime(DateTime time) {
    final local = time.toLocal();
    final minutes = local.timeZoneOffset.inMinutes.abs();
    String two(int v) => v.toString().padLeft(2, '0');
    final sign = local.timeZoneOffset.isNegative ? '-' : '+';
    final base = local.toIso8601String().split('.').first;
    return '$base$sign${two(minutes ~/ 60)}:${two(minutes % 60)}';
  }
}
