import 'package:flutter/material.dart';

String visitorEventTypeLabel(String type) =>
    switch (type.trim().toUpperCase()) {
      'ENTERTAINMENT' => 'Giải trí',
      'SALE' => 'Khuyến mãi',
      'EXHIBITION' => 'Triển lãm',
      'WORKSHOP' => 'Workshop',
      'STORE_OPENING' => 'Khai trương',
      'COMMUNITY' => 'Cộng đồng',
      _ => type.trim(),
    };

String normalizeEventQuery(String text) {
  var value = text.toLowerCase().trim();
  const accents = [
    'àáạảãâầấậẩẫăằắặẳẵ',
    'èéẹẻẽêềếệểễ',
    'ìíịỉĩ',
    'òóọỏõôồốộổỗơờớợởỡ',
    'ùúụủũưừứựửữ',
    'ỳýỵỷỹ',
    'đ',
  ];
  const letters = ['a', 'e', 'i', 'o', 'u', 'y', 'd'];
  for (var i = 0; i < accents.length; i++) {
    value = value.replaceAll(RegExp('[${accents[i]}]'), letters[i]);
  }
  return value.replaceAll(RegExp(r'\s+'), ' ');
}

class VisitorEvent {
  const VisitorEvent({
    required this.title,
    required this.building,
    required this.location,
    required this.schedule,
    required this.description,
    required this.isOngoing,
    required this.icon,
    this.id,
    this.buildingId,
    this.poiId,
    this.poiIds = const [],
    this.bannerUrl,
    this.scope,
    this.type,
    this.startTime,
    this.endTime,
  });
  final String title, building, location, schedule, description;
  final String? id, buildingId, poiId, bannerUrl;
  final List<String> poiIds;
  final String? scope, type;
  final DateTime? startTime, endTime;
  final bool isOngoing;
  final IconData icon;
  String? get typeLabel =>
      type?.trim().isNotEmpty == true ? visitorEventTypeLabel(type!) : null;
}
