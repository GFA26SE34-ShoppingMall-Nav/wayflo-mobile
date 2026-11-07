import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';

/// One turn of the conversation as the assistant service expects it.
class AssistantTurn {
  const AssistantTurn({required this.fromVisitor, required this.text});

  final bool fromVisitor;
  final String text;

  Map<String, Object?> toJson() => {
    'role': fromVisitor ? 'user' : 'assistant',
    'content': text,
  };
}

/// What the app already knows about the visitor's situation.
class AssistantContext {
  const AssistantContext({
    this.buildingId,
    this.floorId,
    this.routeMode,
    this.location,
    this.capabilities = const [],
  });

  final String? buildingId;
  final String? floorId;
  final String? routeMode;
  final AssistantDeviceLocation? location;

  /// What this app can do for the chat, such as [qrStart].
  final List<String> capabilities;

  /// The app reads a start-point QR from a photo and sends its code.
  static const qrStart = 'QR_START';
}

/// Ephemeral per-turn position; never saved in conversation text or storage.
class AssistantDeviceLocation {
  const AssistantDeviceLocation({
    required this.latitude,
    required this.longitude,
    required this.at,
    this.accuracyM,
  });
  final double latitude, longitude;
  final double? accuracyM;
  final DateTime at;
  bool get usable {
    final age = DateTime.now().difference(at);
    return !age.isNegative &&
        age <= const Duration(minutes: 2) &&
        latitude.isFinite &&
        latitude.abs() <= 90 &&
        longitude.isFinite &&
        longitude.abs() <= 180 &&
        (accuracyM == null || (accuracyM!.isFinite && accuracyM! > 0));
  }

  Map<String, Object> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'at': at.toUtc().toIso8601String(),
    'accuracyM': ?accuracyM,
  };
}

/// Something the visitor did instead of (or as well as) typing, sent with the turn.
sealed class AssistantEvent {
  const AssistantEvent();

  Map<String, Object?> toJson();
}

/// A quick change of a planned visit the visitor tapped ("Rút ngắn"): its fixed value is done by code on the server.
class AssistantVisitAction extends AssistantEvent {
  const AssistantVisitAction(this.value);

  final String value;

  @override
  Map<String, Object?> toJson() => {'type': 'VISIT_ACTION', 'value': value};
}

/// A button under a card: its label, and the value sent back as an [AssistantVisitAction].
class AssistantCardAction {
  const AssistantCardAction({required this.label, required this.value});

  final String label, value;

  static AssistantCardAction? fromJson(Object? json) {
    if (json is! Map) return null;
    final label = json['label']?.toString() ?? '';
    final value = json['value']?.toString() ?? '';
    if (label.isEmpty || value.isEmpty) return null;
    return AssistantCardAction(label: label, value: value);
  }
}

/// The code of a start-point QR the visitor sent (read from a photo by the app) instead of words.
class AssistantStartEvent extends AssistantEvent {
  const AssistantStartEvent({required this.code, this.via});

  final String code;

  /// PHOTO (taken just now) or UPLOAD (picked from the gallery).
  final String? via;

  @override
  Map<String, Object?> toJson() => {
    'type': 'START_SET',
    'code': code,
    'via': ?via,
  };
}

sealed class AssistantCard {
  const AssistantCard({
    this.buildingId,
    required this.title,
    this.subtitle = '',
  });

  final String? buildingId;
  final String title, subtitle;

  static AssistantCard? fromJson(Object? json) {
    if (json is! Map) return null;
    if (json['type'] == 'ROUTE') return AssistantRouteCard.fromJson(json);
    final title = json['title']?.toString() ?? '';
    if (title.isEmpty) return null;
    final subtitle = json['subtitle']?.toString() ?? '';
    final buildingId = json['buildingId']?.toString();
    switch (json['type']) {
      case 'POI':
        final id = json['poiId']?.toString() ?? '';
        if (id.isEmpty) return null;
        return AssistantPoiCard(
          poiId: id,
          title: title,
          subtitle: subtitle,
          buildingId: buildingId,
          floorId: json['floorId']?.toString(),
          spaceId: json['spaceId']?.toString(),
          category: json['category']?.toString(),
          rating: (json['rating'] as num?)?.toDouble(),
          openNow: json['openNow'] is bool ? json['openNow'] as bool : null,
          buildingName: _text(json['buildingName']),
          floorName: _text(json['floorName']),
          imageUrl: _image(json['imageUrl']),
          hoursToday: _text(json['hoursToday']),
        );
      case 'EVENT':
        final id = json['eventId']?.toString() ?? '';
        if (id.isEmpty) return null;
        return AssistantEventCard(
          eventId: id,
          title: title,
          subtitle: subtitle,
          buildingId: buildingId,
          poiId: json['poiId']?.toString(),
          buildingName: _text(json['buildingName']),
          venueName: _text(json['venueName']),
          eventType: _text(json['eventType']),
          startTime: DateTime.tryParse(json['startTime']?.toString() ?? ''),
          endTime: DateTime.tryParse(json['endTime']?.toString() ?? ''),
          live: json['live'] is bool ? json['live'] as bool : null,
          imageUrl: _image(json['imageUrl']),
        );
      case 'AMENITY':
        final id = json['amenityId']?.toString() ?? '';
        if (id.isEmpty) return null;
        final point = AssistantRouteCard.endpoint({'point': json['point']});
        return AssistantAmenityCard(
          amenityId: id,
          kind: json['kind']?.toString() ?? '',
          title: title,
          subtitle: subtitle,
          buildingId: buildingId,
          floorId: _text(json['floorId']),
          spaceId: _text(json['spaceId']),
          point: point is PointEndpoint ? point : null,
          floorName: _text(json['floorName']),
          minutes: (json['minutes'] as num?)?.round(),
          distanceM: (json['distanceM'] as num?)?.round(),
        );
      case 'ITINERARY':
        final id = json['itineraryId']?.toString() ?? '';
        final raw = json['stops'];
        final stops = [
          if (raw is List)
            for (final stop in raw) ?AssistantItineraryStop.fromJson(stop),
        ];
        if (id.isEmpty || stops.isEmpty) return null;
        return AssistantItineraryCard(
          itineraryId: id,
          planId: _text(json['planId']),
          proposalId: _text(json['proposalId']),
          planVersion: (json['planVersion'] as num?)?.toInt(),
          title: title,
          subtitle: subtitle,
          buildingId: buildingId,
          totalMinutes: (json['totalMinutes'] as num?)?.round(),
          walkMinutes: (json['walkMinutes'] as num?)?.round(),
          stops: stops,
          actions: [
            if (json['actions'] case final List actions)
              for (final action in actions)
                ?AssistantCardAction.fromJson(action),
          ],
        );
      case 'BUILDING':
        final id = json['buildingId']?.toString() ?? '';
        if (id.isEmpty) return null;
        return AssistantBuildingCard(
          buildingId: id,
          title: title,
          subtitle: subtitle,
          imageUrl: _image(json['imageUrl']),
          hours: _text(json['hours']),
          openNow: json['openNow'] is bool ? json['openNow'] as bool : null,
        );
    }
    return null;
  }

  static String? _text(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  /// Only https pictures are shown; anything else is ignored rather than fetched.
  static String? _image(Object? value) {
    final text = _text(value);
    return text != null && text.startsWith('https://') ? text : null;
  }
}

class AssistantPoiCard extends AssistantCard {
  const AssistantPoiCard({
    required this.poiId,
    required super.title,
    super.subtitle,
    super.buildingId,
    this.floorId,
    this.spaceId,
    this.category,
    this.rating,
    this.openNow,
    this.buildingName,
    this.floorName,
    this.imageUrl,
    this.hoursToday,
  });

  final String poiId;
  final String? floorId, spaceId, category;
  final double? rating;
  final bool? openNow;
  final String? buildingName, floorName, imageUrl, hoursToday;
}

class AssistantEventCard extends AssistantCard {
  const AssistantEventCard({
    required this.eventId,
    required super.title,
    super.subtitle,
    super.buildingId,
    this.poiId,
    this.buildingName,
    this.venueName,
    this.eventType,
    this.startTime,
    this.endTime,
    this.live,
    this.imageUrl,
  });

  final String eventId;
  final String? poiId, buildingName, venueName, eventType, imageUrl;
  final DateTime? startTime, endTime;
  final bool? live;
}

class AssistantBuildingCard extends AssistantCard {
  const AssistantBuildingCard({
    required String buildingId,
    required super.title,
    super.subtitle,
    this.imageUrl,
    this.hours,
    this.openNow,
  }) : super(buildingId: buildingId);

  final String? imageUrl, hours;
  final bool? openNow;
}

/// A walk the assistant worked out from where the visitor stands: shown in the chat, opened on the map at once.
class AssistantRouteCard extends AssistantCard {
  const AssistantRouteCard({
    required this.routeId,
    required String buildingId,
    required super.title,
    required this.from,
    required this.to,
    this.fromLabel,
    this.toPoiId,
    this.toFloorName,
    this.mode = RouteMode.fastest,
    this.distanceM,
    this.minutes,
    this.floors,
    this.rides = const [],
    this.steps = const [],
    this.endsBeside = false,
    this.warnings = const [],
  }) : super(buildingId: buildingId);

  final String routeId;
  final RouteEndpoint from, to;
  final String? fromLabel, toPoiId, toFloorName;
  final RouteMode mode;
  final int? distanceM, minutes, floors;

  /// Rides on the way (elevator, escalator, stairs), in order.
  final List<String> rides;

  /// The first steps in words; the map shows them all.
  final List<String> steps;
  final bool endsBeside;
  final List<String> warnings;

  static AssistantRouteCard? fromJson(Map<dynamic, dynamic> json) {
    final id = json['routeId']?.toString() ?? '';
    final buildingId = json['buildingId']?.toString() ?? '';
    final title = json['toLabel']?.toString().trim() ?? '';
    final from = endpoint(json['from']);
    final to = endpoint(json['to']);
    if (id.isEmpty ||
        buildingId.isEmpty ||
        title.isEmpty ||
        from == null ||
        to == null) {
      return null;
    }
    List<String> texts(Object? raw) => [
      if (raw is List)
        for (final item in raw)
          if (item?.toString().trim() case final String text
              when text.isNotEmpty)
            text,
    ];
    final mode = json['mode']?.toString();
    return AssistantRouteCard(
      routeId: id,
      buildingId: buildingId,
      title: title,
      from: from,
      to: to,
      fromLabel: AssistantCard._text(json['fromLabel']),
      toPoiId: AssistantCard._text(json['toPoiId']),
      toFloorName: AssistantCard._text(json['toFloorName']),
      mode: RouteMode.values.firstWhere(
        (m) => m.code == mode,
        orElse: () => RouteMode.fastest,
      ),
      distanceM: (json['distanceM'] as num?)?.round(),
      minutes: (json['minutes'] as num?)?.round(),
      floors: (json['floors'] as num?)?.round(),
      rides: texts(json['rides']),
      steps: texts(json['steps']),
      endsBeside: json['arrival'] == 'beside',
      warnings: texts(json['warnings']),
    );
  }

  /// `{poiId}`, `{spaceId}` or `{point: {floorId, x, y}}` as the route API takes it.
  static RouteEndpoint? endpoint(Object? json) {
    if (json is! Map) return null;
    final poiId = AssistantCard._text(json['poiId']);
    if (poiId != null) return PoiEndpoint(poiId);
    final spaceId = AssistantCard._text(json['spaceId']);
    if (spaceId != null) return SpaceEndpoint(spaceId);
    final point = json['point'];
    if (point is Map) {
      final floorId = AssistantCard._text(point['floorId']);
      final x = point['x'], y = point['y'];
      if (floorId != null && x is num && y is num) {
        return PointEndpoint(
          floorId: floorId,
          x: x.toDouble(),
          y: y.toDouble(),
        );
      }
    }
    return null;
  }
}

/// A restroom, lift, escalator or stairs the assistant found: a room or a lift's stop, not a POI.
class AssistantAmenityCard extends AssistantCard {
  const AssistantAmenityCard({
    required this.amenityId,
    required this.kind,
    required super.title,
    super.subtitle,
    super.buildingId,
    this.floorId,
    this.spaceId,
    this.point,
    this.floorName,
    this.minutes,
    this.distanceM,
  });

  final String amenityId;

  /// RESTROOM, ELEVATOR, ESCALATOR or STAIRS.
  final String kind;
  final String? floorId, spaceId, floorName;
  final PointEndpoint? point;

  /// The walk from where the visitor stands, when the assistant knows it.
  final int? minutes, distanceM;
}

/// One stop of a visit the assistant planned.
class AssistantItineraryStop {
  const AssistantItineraryStop({
    required this.poiId,
    required this.title,
    this.floorName,
    this.purpose,
    this.arriveAt,
    this.leaveAt,
    this.stage,
    this.overlapsStage,
    this.badge,
  });

  final String poiId, title;
  final String? floorName, purpose, arriveAt, leaveAt;

  /// The number of this stop in the plan, and the stop it happens at the same time as (a child plays while the
  /// visitor has a coffee). Stops are listed in time order, so the number is not always the position.
  final int? stage, overlapsStage;

  /// NEW or CHANGED in the plan just changed.
  final String? badge;

  static AssistantItineraryStop? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['poiId']?.toString() ?? '';
    final title = json['title']?.toString() ?? '';
    if (id.isEmpty || title.isEmpty) return null;
    return AssistantItineraryStop(
      poiId: id,
      title: title,
      floorName: AssistantCard._text(json['floorName']),
      purpose: AssistantCard._text(json['purpose']),
      arriveAt: AssistantCard._text(json['arriveAt']),
      leaveAt: AssistantCard._text(json['leaveAt']),
      stage: json['stage'] is int ? json['stage'] as int : null,
      overlapsStage: json['overlapsStage'] is int
          ? json['overlapsStage'] as int
          : null,
      badge: AssistantCard._text(json['badge']),
    );
  }
}

/// A visit of several stops in order (shop, then play, then eat), with the times at each.
class AssistantItineraryCard extends AssistantCard {
  const AssistantItineraryCard({
    required this.itineraryId,
    this.planId,
    this.proposalId,
    this.planVersion,
    required super.title,
    super.subtitle,
    super.buildingId,
    this.totalMinutes,
    this.walkMinutes,
    this.stops = const [],
    this.actions = const [],
  });

  final String itineraryId;
  final String? planId, proposalId;
  final int? planVersion;
  final int? totalMinutes, walkMinutes;
  final List<AssistantItineraryStop> stops;

  /// Quick changes of the plan ("Thêm điểm", "Rút ngắn", "Hoàn tác").
  final List<AssistantCardAction> actions;
}

/// A choice the assistant offers in its question; [value] goes back with the answer.
class AssistantClarifyOption {
  const AssistantClarifyOption({
    required this.label,
    required this.value,
    this.action,
    this.group,
  });

  final String label, value;

  /// Options of a question that allows several answers come in groups; one answer per group except "want".
  final String? group;

  /// [sendQr]: the button opens the photo sheet instead of answering with [value]. [visit]: it sends [value] as an
  /// [AssistantVisitAction].
  final String? action;

  static const sendQr = 'SEND_QR';
  static const visit = 'VISIT';

  bool get opensQrSheet => action == sendQr;
}

/// The one question the assistant asks back (which building, where you stand, keep this in mind?).
class AssistantClarify {
  const AssistantClarify({
    required this.id,
    required this.kind,
    required this.question,
    this.options = const [],
    this.allowFreeText = true,
    this.multi = false,
  });

  final String id, kind, question;
  final List<AssistantClarifyOption> options;
  final bool allowFreeText;

  /// Several options may be picked, then sent together.
  final bool multi;

  static AssistantClarify? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id']?.toString() ?? '';
    final question = json['question']?.toString() ?? '';
    if (id.isEmpty || question.isEmpty) return null;
    final raw = json['options'];
    return AssistantClarify(
      id: id,
      kind: json['kind']?.toString() ?? '',
      question: question,
      options: [
        if (raw is List)
          for (final option in raw)
            if (option is Map &&
                (option['label']?.toString() ?? '').isNotEmpty &&
                (option['value']?.toString() ?? '').isNotEmpty)
              AssistantClarifyOption(
                label: option['label'].toString(),
                value: option['value'].toString(),
                action: option['action']?.toString(),
                group: option['group']?.toString(),
              ),
      ],
      allowFreeText: json['allowFreeText'] != false,
      multi: json['multi'] == true,
    );
  }
}

/// The option the visitor tapped, sent with their next message.
class AssistantReplyTo {
  const AssistantReplyTo({
    required this.clarifyId,
    this.value = '',
    this.values = const [],
  });

  final String clarifyId, value;

  /// The options picked at once, for a question that allows several.
  final List<String> values;

  Map<String, Object?> toJson() => {
    'clarifyId': clarifyId,
    'value': value,
    if (values.isNotEmpty) 'values': values,
  };
}

/// One earlier conversation, as the list of old chats shows it.
class AssistantConversationSummary {
  const AssistantConversationSummary({
    required this.conversationId,
    required this.title,
    this.preview = '',
    this.updatedAt,
    this.turns = 0,
  });

  final String conversationId, title, preview;
  final DateTime? updatedAt;
  final int turns;

  static AssistantConversationSummary? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['conversationId']?.toString() ?? '';
    final title = json['title']?.toString() ?? '';
    if (id.isEmpty || title.isEmpty) return null;
    return AssistantConversationSummary(
      conversationId: id,
      title: title,
      preview: json['preview']?.toString() ?? '',
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
      turns: (json['turns'] as num?)?.round() ?? 0,
    );
  }
}

/// A message of an earlier conversation; the assistant's ones carry their whole answer (cards, questions).
class AssistantStoredMessage {
  const AssistantStoredMessage({
    required this.fromVisitor,
    required this.text,
    this.reply,
    this.feedback,
  });

  final bool fromVisitor;
  final String text;
  final AssistantReply? reply;

  /// The visitor's own thumbs up / down on this answer, when they gave one.
  final AssistantFeedback? feedback;
}

enum AssistantRating {
  like('LIKE'),
  dislike('DISLIKE');

  const AssistantRating(this.code);
  final String code;
}

/// The visitor's rating of one answer, with what they wrote (one text: the sheet's suggestions only fill it in).
class AssistantFeedback {
  const AssistantFeedback(this.rating, {this.comment});

  static const maxComment = 300;

  final AssistantRating rating;
  final String? comment;

  static AssistantFeedback? fromJson(Object? json) {
    if (json is! Map) return null;
    final rating = switch (json['rating']) {
      'LIKE' => AssistantRating.like,
      'DISLIKE' => AssistantRating.dislike,
      _ => null,
    };
    if (rating == null) return null;
    final comment = json['comment']?.toString().trim();
    return AssistantFeedback(
      rating,
      comment: comment == null || comment.isEmpty ? null : comment,
    );
  }
}

/// An earlier conversation with its messages, to carry on with it.
class AssistantConversation {
  const AssistantConversation({
    required this.conversationId,
    required this.title,
    this.messages = const [],
  });

  final String conversationId, title;
  final List<AssistantStoredMessage> messages;

  static AssistantConversation? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['conversationId']?.toString() ?? '';
    if (id.isEmpty) return null;
    final raw = json['messages'];
    return AssistantConversation(
      conversationId: id,
      title: json['title']?.toString() ?? '',
      messages: [
        if (raw is List)
          for (final m in raw)
            if (m is Map && (m['content']?.toString() ?? '').trim().isNotEmpty)
              AssistantStoredMessage(
                fromVisitor: m['role'] == 'user',
                text: m['content'].toString(),
                reply: m['answer'] is Map<String, dynamic>
                    ? AssistantReply.fromJson(
                        m['answer'] as Map<String, dynamic>,
                      )
                    : null,
                feedback: AssistantFeedback.fromJson(m['feedback']),
              ),
      ],
    );
  }
}

enum AssistantActionType { startRoute, openPoi, openEvent }

class AssistantAction {
  const AssistantAction({
    required this.type,
    required this.label,
    required this.buildingId,
    this.poiId,
    this.eventId,
  });

  final AssistantActionType type;
  final String label, buildingId;
  final String? poiId, eventId;

  static AssistantAction? fromJson(Object? json) {
    if (json is! Map) return null;
    final type = switch (json['type']) {
      'START_ROUTE' => AssistantActionType.startRoute,
      'OPEN_POI' => AssistantActionType.openPoi,
      'OPEN_EVENT' => AssistantActionType.openEvent,
      _ => null,
    };
    final buildingId = json['buildingId']?.toString() ?? '';
    final label = json['label']?.toString() ?? '';
    if (type == null || buildingId.isEmpty || label.isEmpty) return null;
    return AssistantAction(
      type: type,
      label: label,
      buildingId: buildingId,
      poiId: json['poiId']?.toString(),
      eventId: json['eventId']?.toString(),
    );
  }
}

class AssistantReply {
  const AssistantReply({
    required this.reply,
    this.conversationId,
    this.messageId,
    this.intent = 'CHAT',
    this.cards = const [],
    this.actions = const [],
    this.suggestions = const [],
    this.clarify,
    this.degraded = false,
  });

  final String reply, intent;
  final String? conversationId;

  /// The answer's own id: the visitor rates the answer by it.
  final String? messageId;
  final List<AssistantCard> cards;
  final List<AssistantAction> actions;
  final List<String> suggestions;

  /// The question asked back, with its options; null when the answer asks nothing.
  final AssistantClarify? clarify;

  /// The answer was rebuilt from what the building service returned because the model's own wording could not be trusted.
  final bool degraded;

  factory AssistantReply.fromJson(Map<String, dynamic> json) {
    List<T> list<T>(Object? raw, T? Function(Object?) read) {
      if (raw is! List) return const [];
      return [
        for (final item in raw)
          if (read(item) case final T value) value,
      ];
    }

    return AssistantReply(
      reply: json['reply']?.toString() ?? '',
      conversationId: json['conversationId']?.toString(),
      messageId: switch (json['messageId']?.toString()) {
        final id? when id.isNotEmpty => id,
        _ => null,
      },
      intent: json['intent']?.toString() ?? 'CHAT',
      cards: list(json['cards'], AssistantCard.fromJson),
      actions: list(json['actions'], AssistantAction.fromJson),
      suggestions: list(
        json['suggestions'],
        (s) => s is String && s.trim().isNotEmpty ? s.trim() : null,
      ),
      clarify: AssistantClarify.fromJson(json['clarify']),
      degraded: json['degraded'] == true,
    );
  }
}
