class BuildingFloorModel {
  const BuildingFloorModel({
    required this.id,
    required this.name,
    this.floorNumber,
  });

  final String id;
  final String name;
  final int? floorNumber;

  factory BuildingFloorModel.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? json['floorId'] ?? json['floor_id'] ?? '')
        .toString();
    final name = (json['name'] ?? json['floorName'] ?? json['floor_name'] ?? '')
        .toString();
    final number = json['floorNumber'] ?? json['floor_number'];
    return BuildingFloorModel(
      id: id,
      name: name,
      floorNumber: number is num ? number.toInt() : int.tryParse('$number'),
    );
  }
}
