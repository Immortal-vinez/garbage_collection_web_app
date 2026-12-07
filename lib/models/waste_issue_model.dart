import 'package:garbage_collection_app/data/local_db.dart';

class WasteIssue {
  final String id;
  final String userId;
  final String type;
  final String title;
  final String description;
  final Map<String, dynamic> location;
  final List<String> photoUrls;
  final String status;
  final String priority;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? resolvedAt;
  final String? resolvedBy;
  final String? resolution;

  const WasteIssue({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.description,
    required this.location,
    required this.photoUrls,
    required this.status,
    required this.priority,
    required this.createdAt,
    required this.updatedAt,
    this.resolvedAt,
    this.resolvedBy,
    this.resolution,
  });

  bool get isResolved => status == 'resolved' || status == 'rejected';
  bool get isUserEditable => status == 'reported';

  Duration? get responseTime =>
      resolvedAt?.difference(createdAt);

  String get statusDisplay {
    const labels = {
      'reported': '🔴 Reported',
      'acknowledged': '🟡 Acknowledged',
      'in_progress': '🔵 In Progress',
      'resolved': '🟢 Resolved',
      'rejected': '⚫ Rejected',
    };
    return labels[status] ?? status;
  }

  String get typeDisplay {
    const labels = {
      'overflowing_bin': 'Overflowing Bin',
      'missed_pickup': 'Missed Pickup',
      'damaged_container': 'Damaged Container',
      'illegal_dumping': 'Illegal Dumping',
      'other': 'Other Issue',
    };
    return labels[type] ?? type;
  }

  factory WasteIssue.fromFirestore(Map<String, dynamic> data, String id) {
    return WasteIssue(
      id: id,
      userId: data['userId'] as String? ?? '',
      type: data['type'] as String? ?? 'other',
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      location: data['location'] is Map
          ? Map<String, dynamic>.from(data['location'] as Map)
          : {},
      photoUrls: data['photoUrls'] is List
          ? List<String>.from(data['photoUrls'] as List)
          : [],
      status: data['status'] as String? ?? 'reported',
      priority: data['priority'] as String? ?? 'medium',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      resolvedAt: (data['resolvedAt'] as Timestamp?)?.toDate(),
      resolvedBy: data['resolvedBy'] as String?,
      resolution: data['resolution'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'type': type,
      'title': title,
      'description': description,
      'location': location,
      'photoUrls': photoUrls,
      'status': status,
      'priority': priority,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'resolvedAt':
          resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
      'resolvedBy': resolvedBy,
      'resolution': resolution,
    };
  }
}
