import 'package:equatable/equatable.dart';

enum LeadStatus {
  newLead('new'),
  contacted('contacted'),
  qualified('qualified'),
  won('won'),
  lost('lost');

  const LeadStatus(this.value);

  final String value;

  bool get isClosed => this == won || this == lost;

  static LeadStatus fromValue(String value) {
    return LeadStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => LeadStatus.newLead,
    );
  }
}

class Lead extends Equatable {
  const Lead({
    required this.id,
    required this.name,
    required this.company,
    required this.phone,
    required this.status,
    required this.assignedTo,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Lead.fromJson(Map<String, dynamic> json) {
    return Lead(
      id: json['id'] as String,
      name: json['name'] as String,
      company: json['company'] as String,
      phone: json['phone'] as String,
      status: LeadStatus.fromValue(json['status'] as String),
      assignedTo: json['assignedTo'] as String,
      version: json['version'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  final String id;
  final String name;
  final String company;
  final String phone;
  final LeadStatus status;
  final String assignedTo;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'company': company,
      'phone': phone,
      'status': status.value,
      'assignedTo': assignedTo,
      'version': version,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
    };
  }

  Lead copyWith({
    String? name,
    String? company,
    String? phone,
    LeadStatus? status,
    int? version,
    DateTime? updatedAt,
  }) {
    return Lead(
      id: id,
      name: name ?? this.name,
      company: company ?? this.company,
      phone: phone ?? this.phone,
      status: status ?? this.status,
      assignedTo: assignedTo,
      version: version ?? this.version,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    company,
    phone,
    status,
    assignedTo,
    version,
    createdAt,
    updatedAt,
  ];
}
