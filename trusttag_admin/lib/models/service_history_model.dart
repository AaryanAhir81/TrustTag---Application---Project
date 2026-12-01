enum ServiceStatus { completed, inProgress, pending }

extension ServiceStatusExtension on ServiceStatus {
  String get label {
    switch (this) {
      case ServiceStatus.completed:
        return 'Completed';
      case ServiceStatus.inProgress:
        return 'In Progress';
      case ServiceStatus.pending:
        return 'Pending';
    }
  }

  static ServiceStatus fromString(String? val) {
    if (val == null) return ServiceStatus.completed;
    final lower = val.toLowerCase().trim();
    if (lower.contains('progress')) return ServiceStatus.inProgress;
    if (lower.contains('pending')) return ServiceStatus.pending;
    return ServiceStatus.completed;
  }
}

class ServiceHistoryModel {
  final String id;
  final String productId;
  String productName;
  String serialNumber;
  String serviceCenter;
  String serviceType;
  String date;
  String cost;
  ServiceStatus status;
  String notes;
  int recordIndex;

  ServiceHistoryModel({
    required this.id,
    this.productId = '',
    required this.productName,
    required this.serialNumber,
    required this.serviceCenter,
    required this.serviceType,
    required this.date,
    required this.cost,
    required this.status,
    this.notes = '',
    this.recordIndex = 0,
  });

  ServiceHistoryModel copyWith({
    String? id,
    String? productId,
    String? productName,
    String? serialNumber,
    String? serviceCenter,
    String? serviceType,
    String? date,
    String? cost,
    ServiceStatus? status,
    String? notes,
    int? recordIndex,
  }) {
    return ServiceHistoryModel(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      serialNumber: serialNumber ?? this.serialNumber,
      serviceCenter: serviceCenter ?? this.serviceCenter,
      serviceType: serviceType ?? this.serviceType,
      date: date ?? this.date,
      cost: cost ?? this.cost,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      recordIndex: recordIndex ?? this.recordIndex,
    );
  }

  factory ServiceHistoryModel.fromProductMap({
    required String productId,
    required String productName,
    required String serialNumber,
    required int index,
    required Map<String, dynamic> map,
  }) {
    final status = ServiceStatusExtension.fromString(map['status'] as String?);
    final id = map['id'] as String? ?? 'SR-$productId-$index';
    final serviceCenter = map['provider'] as String? ??
        map['serviceCenter'] as String? ??
        'Authorized Service Center';
    final serviceType = map['title'] as String? ??
        map['serviceType'] as String? ??
        'General Maintenance';
    final date = map['date'] as String? ?? 'Recent';
    final cost = map['cost'] as String? ?? 'Under Warranty';
    final notes = map['notes'] as String? ?? '';

    return ServiceHistoryModel(
      id: id,
      productId: productId,
      productName: productName,
      serialNumber: serialNumber,
      serviceCenter: serviceCenter,
      serviceType: serviceType,
      date: date,
      cost: cost,
      status: status,
      notes: notes,
      recordIndex: index,
    );
  }

  factory ServiceHistoryModel.fromJson(Map<String, dynamic> json) {
    return ServiceHistoryModel(
      id: json['id'] as String? ?? '',
      productId: json['productId'] as String? ?? '',
      productName: json['productName'] as String? ?? '',
      serialNumber: json['serialNumber'] as String? ?? '',
      serviceCenter: json['provider'] as String? ??
          json['serviceCenter'] as String? ??
          'Authorized Service Center',
      serviceType: json['title'] as String? ??
          json['serviceType'] as String? ??
          'General Maintenance',
      date: json['date'] as String? ?? '',
      cost: json['cost'] as String? ?? 'Under Warranty',
      status: ServiceStatusExtension.fromString(json['status'] as String?),
      notes: json['notes'] as String? ?? '',
      recordIndex: json['recordIndex'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productId': productId,
      'productName': productName,
      'serialNumber': serialNumber,
      'provider': serviceCenter,
      'serviceCenter': serviceCenter,
      'title': serviceType,
      'serviceType': serviceType,
      'date': date,
      'cost': cost,
      'status': status.name,
      'notes': notes,
    };
  }
}
