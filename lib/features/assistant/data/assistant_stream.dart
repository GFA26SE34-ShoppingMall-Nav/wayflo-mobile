import 'dart:convert';

import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';

class SseEvent {
  const SseEvent(this.name, this.data);
  final String name;
  final String data;
}

Stream<SseEvent> parseSse(Stream<List<int>> bytes) async* {
  String? name;
  final data = <String>[];
  await for (final line
      in utf8.decoder.bind(bytes).transform(const LineSplitter())) {
    if (line.isEmpty) {
      if (name != null || data.isNotEmpty) {
        yield SseEvent(name ?? 'message', data.join('\n'));
      }
      name = null;
      data.clear();
    } else if (line.startsWith(':')) {
      continue;
    } else if (line.startsWith('event:')) {
      name = line.substring(6).trim();
    } else if (line.startsWith('data:')) {
      final value = line.substring(5);
      data.add(value.startsWith(' ') ? value.substring(1) : value);
    }
  }
}

sealed class AssistantStreamEvent {
  const AssistantStreamEvent();
}

final class AssistantStreamPartial extends AssistantStreamEvent {
  const AssistantStreamPartial(this.reply);
  final AssistantReply reply;
}

final class AssistantStreamReset extends AssistantStreamEvent {
  const AssistantStreamReset();
}

final class AssistantStreamDone extends AssistantStreamEvent {
  const AssistantStreamDone(this.reply);
  final AssistantReply reply;
}

final class AssistantStreamFailure implements Exception {
  const AssistantStreamFailure(this.code, this.message);
  final String code;
  final String message;
}

Stream<AssistantStreamEvent> assistantEvents(Stream<SseEvent> events) async* {
  final partial = <String, dynamic>{};
  final text = StringBuffer();
  await for (final event in events) {
    final data = _decode(event.data);
    switch (event.name) {
      case 'delta':
        if (data is Map && data['text'] is String) {
          text.write(data['text']);
          partial['reply'] = text.toString();
          yield AssistantStreamPartial(AssistantReply.fromJson(partial));
        }
      case 'cards' || 'actions' || 'suggestions' when data is List:
        partial[event.name] = data;
        partial['reply'] = text.toString();
        yield AssistantStreamPartial(AssistantReply.fromJson(partial));
      case 'clarify' when data is Map:
        partial['clarify'] = data;
        partial['reply'] = text.toString();
        yield AssistantStreamPartial(AssistantReply.fromJson(partial));
      case 'reset':
        partial.clear();
        text.clear();
        yield const AssistantStreamReset();
      case 'done' when data is Map:
        yield AssistantStreamDone(
          AssistantReply.fromJson(Map<String, dynamic>.from(data)),
        );
        return;
      case 'error':
        throw AssistantStreamFailure(
          data is Map ? data['code']?.toString() ?? '' : '',
          data is Map ? data['message']?.toString() ?? '' : '',
        );
    }
  }
  throw const AssistantStreamFailure(
    '',
    'The answer stopped before it was done',
  );
}

Object? _decode(String data) {
  try {
    return jsonDecode(data);
  } on FormatException {
    return null;
  }
}
