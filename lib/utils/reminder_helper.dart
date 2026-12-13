import 'package:flutter/material.dart';
import '../models/maintenance_models.dart';

enum ServiceStatusLevel { safe, warning, overdue }

class ServiceReminderStatus {
  final ServiceStatusLevel level;
  final String title;
  final String subtitle;
  final Color color;
  final IconData icon;

  ServiceReminderStatus({
    required this.level,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.icon,
  });
}

class ReminderHelper {
  static ServiceReminderStatus evaluate({
    required Asset asset,
    required ServiceLog latestLog,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    int? remainingKm;
    if (latestLog.nextServiceKm != null) {
      remainingKm = latestLog.nextServiceKm! - asset.currentOdometer;
    }

    int? remainingDays;
    if (latestLog.nextServiceDate != null) {
      remainingDays = latestLog.nextServiceDate!.difference(today).inDays;
    }

    if ((remainingKm != null && remainingKm <= 0) ||
        (remainingDays != null && remainingDays < 0)) {
      String detail = remainingKm != null && remainingKm <= 0
          ? 'Lewat ${remainingKm.abs()} km dari target (${latestLog.nextServiceKm} km)'
          : 'Lewat ${remainingDays!.abs()} hari dari jadwal';

      return ServiceReminderStatus(
        level: ServiceStatusLevel.overdue,
        title: 'Wajib ${latestLog.serviceType}!',
        subtitle: detail,
        color: Colors.red.shade600,
        icon: Icons.warning_rounded,
      );
    }

    if ((remainingKm != null && remainingKm <= 500) ||
        (remainingDays != null && remainingDays <= 7)) {
      String detail = remainingKm != null && remainingKm <= 500
          ? 'Sisa $remainingKm km lagi (Target: ${latestLog.nextServiceKm} km)'
          : 'Sisa $remainingDays hari lagi';

      return ServiceReminderStatus(
        level: ServiceStatusLevel.warning,
        title: 'Segera ${latestLog.serviceType}',
        subtitle: detail,
        color: Colors.orange.shade700,
        icon: Icons.access_time_filled_rounded,
      );
    }

    String safeDetail = remainingKm != null
        ? 'Sisa $remainingKm km lagi menuju ${latestLog.nextServiceKm} km'
        : (remainingDays != null
            ? 'Jadwal berikutnya dalam $remainingDays hari'
            : 'Kondisi terpantau aman');

    return ServiceReminderStatus(
      level: ServiceStatusLevel.safe,
      title: '${latestLog.serviceType} Aman',
      subtitle: safeDetail,
      color: Colors.green.shade600,
      icon: Icons.check_circle_rounded,
    );
  }
}