/// The Vietnamese names of the amenity kinds, as the server labels them (and
/// searches by them).
const Map<String, String> amenityLabels = {
  'RESTROOM': 'Nhà vệ sinh',
  'ACCESSIBLE_RESTROOM': 'Nhà vệ sinh người khuyết tật',
  'BABY_CARE': 'Phòng mẹ và bé',
  'INFO_DESK': 'Quầy thông tin',
  'ELEVATOR': 'Thang máy',
  'ESCALATOR': 'Thang cuốn',
  'STAIRS': 'Thang bộ',
  'ATM': 'ATM',
};

String amenityLabel(String kind) => amenityLabels[kind] ?? 'Tiện ích';
