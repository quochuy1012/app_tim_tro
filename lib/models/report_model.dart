class Report {
  final String id;
  final String roomId;
  final String roomTitle;
  final String reporterId;
  final String reporterName;
  final String reporterEmail;
  final String reason;
  final String description;
  final int timestamp;
  final String status; // 'pending', 'resolved', 'dismissed'
  final String? adminNote;
  final String? resolvedBy;
  final int? resolvedAt;

  Report({
    required this.id,
    required this.roomId,
    required this.roomTitle,
    required this.reporterId,
    required this.reporterName,
    required this.reporterEmail,
    required this.reason,
    required this.description,
    required this.timestamp,
    this.status = 'pending',
    this.adminNote,
    this.resolvedBy,
    this.resolvedAt,
  });

  factory Report.fromMap(String id, Map<dynamic, dynamic> map) {
    try {
      // Safe parse for timestamp
      int parseTimestamp(dynamic value) {
        try {
          if (value == null) return DateTime.now().millisecondsSinceEpoch;
          if (value is int) return value;
          if (value is double) return value.toInt();
          if (value is String) {
            final parsed = int.tryParse(value);
            if (parsed != null) return parsed;
          }
          return DateTime.now().millisecondsSinceEpoch;
        } catch (e) {
          print('⚠️ Error parsing timestamp: $e');
          return DateTime.now().millisecondsSinceEpoch;
        }
      }

      // Safe parse for nullable timestamp
      int? parseNullableTimestamp(dynamic value) {
        try {
          if (value == null) return null;
          if (value is int) return value;
          if (value is double) return value.toInt();
          if (value is String) {
            final parsed = int.tryParse(value);
            if (parsed != null) return parsed;
          }
          return null;
        } catch (e) {
          print('⚠️ Error parsing nullable timestamp: $e');
          return null;
        }
      }

      // Safe parse for string
      String parseString(dynamic value, String defaultValue) {
        try {
          if (value == null) return defaultValue;
          if (value is String) return value;
          if (value is bool) return value.toString();
          if (value is num) return value.toString();
          return value.toString();
        } catch (e) {
          print('⚠️ Error parsing string: $e');
          return defaultValue;
        }
      }

      // Safe parse for nullable string
      String? parseNullableString(dynamic value) {
        try {
          if (value == null) return null;
          // Skip non-string types that shouldn't be strings
          if (value is bool) return null;
          if (value is int) return null;
          if (value is double) return null;
          // Only process string values
          if (value is! String) return null;
          if (value.isEmpty) return null;
          return value;
        } catch (e) {
          print('⚠️ Error parsing nullable string: $e');
          return null;
        }
      }

      // Parse each field individually with error handling
      final roomId = parseString(map['roomId'], '');
      final roomTitle = parseString(map['roomTitle'], '');
      final reporterId = parseString(map['reporterId'], '');
      final reporterName = parseString(map['reporterName'], '');
      final reporterEmail = parseString(map['reporterEmail'], '');
      final reason = parseString(map['reason'], '');
      final description = parseString(map['description'], '');
      final timestamp = parseTimestamp(map['timestamp']);
      final status = parseString(map['status'], 'pending');
      final adminNote = parseNullableString(map['adminNote']);
      final resolvedBy = parseNullableString(map['resolvedBy']);
      final resolvedAt = parseNullableTimestamp(map['resolvedAt']);

      return Report(
        id: id,
        roomId: roomId,
        roomTitle: roomTitle,
        reporterId: reporterId,
        reporterName: reporterName,
        reporterEmail: reporterEmail,
        reason: reason,
        description: description,
        timestamp: timestamp,
        status: status,
        adminNote: adminNote,
        resolvedBy: resolvedBy,
        resolvedAt: resolvedAt,
      );
    } catch (e, stackTrace) {
      // Return a default report if parsing fails
      print('❌ Critical error parsing report $id: $e');
      print('Stack trace: $stackTrace');
      return Report(
        id: id,
        roomId: '',
        roomTitle: 'Lỗi parse dữ liệu',
        reporterId: '',
        reporterName: '',
        reporterEmail: '',
        reason: '',
        description: 'Không thể đọc dữ liệu báo cáo: $e',
        timestamp: DateTime.now().millisecondsSinceEpoch,
        status: 'pending',
      );
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'roomId': roomId,
      'roomTitle': roomTitle,
      'reporterId': reporterId,
      'reporterName': reporterName,
      'reporterEmail': reporterEmail,
      'reason': reason,
      'description': description,
      'timestamp': timestamp,
      'status': status,
      'adminNote': adminNote,
      'resolvedBy': resolvedBy,
      'resolvedAt': resolvedAt,
    };
  }
}
