import 'package:garbage_collection_app/data/local_db.dart';

class SubscriptionSchedule {
  final String id;
  final String userId;
  final String subscriptionType;
  final String? subscriptionName;
  final String? frequency;
  final String? serviceAreaId;
  final String? serviceAreaName;
  final String timeFrame;
  final DateTime startDate;
  final DateTime endDate;
  final int? dayOfWeek;
  final int? dayOfMonth;
  final bool autoGeneratePickups;
  final bool isActive;
  final int generatedCount;
  final DateTime createdAt;

  const SubscriptionSchedule({
    required this.id,
    required this.userId,
    required this.subscriptionType,
    this.subscriptionName,
    this.frequency,
    this.serviceAreaId,
    this.serviceAreaName,
    this.timeFrame = '',
    required this.startDate,
    required this.endDate,
    this.dayOfWeek,
    this.dayOfMonth,
    required this.autoGeneratePickups,
    required this.isActive,
    required this.generatedCount,
    required this.createdAt,
  });

  String get frequencyDisplay {
    const labels = {
      'weekly': 'Every week',
      'bi_weekly': 'Every 2 weeks',
      'monthly': 'Monthly',
    };
    return labels[frequency ?? subscriptionType] ??
        subscriptionName ??
        subscriptionType;
  }

  String get scheduleDay {
    final scheduleFrequency = frequency ?? subscriptionType;
    if (scheduleFrequency == 'weekly' && dayOfWeek != null) {
      const days = [
        'Sunday',
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
      ];
      return days[dayOfWeek!];
    }
    if (scheduleFrequency == 'bi_weekly' && dayOfWeek != null) {
      const days = [
        'Sunday',
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
      ];
      return 'Every 2 weeks on ${days[dayOfWeek!]}';
    }
    if (scheduleFrequency == 'monthly' && dayOfMonth != null) {
      return 'Day $dayOfMonth of each month';
    }
    return 'Custom schedule';
  }

  factory SubscriptionSchedule.fromFirestore(
    Map<String, dynamic> data,
    String id,
  ) {
    return SubscriptionSchedule(
      id: id,
      userId: data['userId'] as String? ?? '',
      subscriptionType: data['subscriptionType'] as String? ?? 'weekly',
      subscriptionName: data['subscriptionName'] as String?,
      frequency: data['frequency'] as String?,
      serviceAreaId: data['serviceAreaId'] as String?,
      serviceAreaName: data['serviceAreaName'] as String?,
      timeFrame: data['timeFrame'] as String? ?? '',
      startDate: (data['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate:
          (data['endDate'] as Timestamp?)?.toDate() ??
          DateTime.now().add(const Duration(days: 365)),
      dayOfWeek: data['dayOfWeek'] as int?,
      dayOfMonth: data['dayOfMonth'] as int?,
      autoGeneratePickups: data['autoGeneratePickups'] as bool? ?? true,
      isActive: data['isActive'] as bool? ?? true,
      generatedCount: data['generatedCount'] as int? ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'subscriptionType': subscriptionType,
      'subscriptionName': subscriptionName,
      'frequency': frequency,
      'serviceAreaId': serviceAreaId,
      'serviceAreaName': serviceAreaName,
      'timeFrame': timeFrame,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'dayOfWeek': dayOfWeek,
      'dayOfMonth': dayOfMonth,
      'autoGeneratePickups': autoGeneratePickups,
      'isActive': isActive,
      'generatedCount': generatedCount,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  List<DateTime> generatePickupDates() {
    final dates = <DateTime>[];
    var current = DateTime(startDate.year, startDate.month, startDate.day);
    final scheduleFrequency = frequency ?? subscriptionType;

    if (scheduleFrequency == 'monthly' && dayOfMonth != null) {
      current = DateTime(current.year, current.month, dayOfMonth!);
      if (current.isBefore(startDate)) {
        current = DateTime(current.year, current.month + 1, dayOfMonth!);
      }
    } else if (dayOfWeek != null) {
      final currentWeekday = current.weekday % 7;
      var daysUntilCollection = (dayOfWeek! - currentWeekday + 7) % 7;
      if (daysUntilCollection == 0) daysUntilCollection = 7;
      current = current.add(Duration(days: daysUntilCollection));
    }

    while (current.isBefore(endDate)) {
      dates.add(current);

      if (scheduleFrequency == 'weekly') {
        current = current.add(const Duration(days: 7));
      } else if (scheduleFrequency == 'bi_weekly') {
        current = current.add(const Duration(days: 14));
      } else if (scheduleFrequency == 'monthly') {
        current = DateTime(
          current.year,
          current.month + 1,
          dayOfMonth ?? current.day,
        );
      } else {
        break;
      }
    }

    return dates;
  }
}
