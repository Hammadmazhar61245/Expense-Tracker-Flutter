import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

/// Expense categories matching the wireframe icons, chips, and donut chart.
enum ExpenseCategory {
  food('Food', Icons.restaurant_rounded, AppColors.catFood, AppColors.catFoodBg),
  travel('Travel', Icons.directions_car_rounded, AppColors.catTravel, AppColors.catTravelBg),
  bills('Bills', Icons.bolt_rounded, AppColors.catBills, AppColors.catBillsBg),
  shopping('Shopping', Icons.shopping_bag_rounded, AppColors.catShopping, AppColors.catShoppingBg);

  const ExpenseCategory(this.label, this.icon, this.color, this.softBackground);

  final String label;
  final IconData icon;
  final Color color;
  final Color softBackground;

  static ExpenseCategory fromName(String value) {
    return ExpenseCategory.values.firstWhere(
      (c) => c.name.toLowerCase() == value.toLowerCase() ||
          c.label.toLowerCase() == value.toLowerCase(),
      orElse: () => ExpenseCategory.food,
    );
  }
}

/// Core data model stored in the local `sqflite` database.
class Expense {
  final int? id;
  final String? userId;
  final String title;
  final double amount;
  final ExpenseCategory category;
  final DateTime date;
  final String? receiptPath;
  final String? locationName;
  final double? latitude;
  final double? longitude;

  const Expense({
    this.id,
    this.userId,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
    this.receiptPath,
    this.locationName,
    this.latitude,
    this.longitude,
  });

  Expense copyWith({
    int? id,
    String? userId,
    String? title,
    double? amount,
    ExpenseCategory? category,
    DateTime? date,
    String? receiptPath,
    bool clearReceiptPath = false,
    String? locationName,
    double? latitude,
    double? longitude,
    bool clearLocation = false,
  }) {
    return Expense(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      date: date ?? this.date,
      receiptPath: clearReceiptPath ? null : (receiptPath ?? this.receiptPath),
      locationName: clearLocation ? null : (locationName ?? this.locationName),
      latitude: clearLocation ? null : (latitude ?? this.latitude),
      longitude: clearLocation ? null : (longitude ?? this.longitude),
    );
  }

  /// Convert model to a SQLite row map.
  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      'title': title,
      'amount': amount,
      'category': category.name,
      'date': date.toIso8601String(),
      'receipt_path': receiptPath,
      'location_name': locationName,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  /// Rebuild model from a SQLite row map.
  factory Expense.fromMap(Map<String, Object?> map) {
    return Expense(
      id: map['id'] as int?,
      userId: map['user_id'] as String?,
      title: (map['title'] as String?) ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      category: ExpenseCategory.fromName((map['category'] as String?) ?? 'food'),
      date: DateTime.tryParse((map['date'] as String?) ?? '') ?? DateTime.now(),
      receiptPath: map['receipt_path'] as String?,
      locationName: map['location_name'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }

  bool get hasCoordinates => latitude != null && longitude != null;

  String get formattedCoordinates {
    if (!hasCoordinates) return '';
    final latDir = latitude! >= 0 ? 'N' : 'S';
    final lngDir = longitude! >= 0 ? 'E' : 'W';
    return '${latitude!.abs().toStringAsFixed(4)}° $latDir, '
        '${longitude!.abs().toStringAsFixed(4)}° $lngDir';
  }

  /// Friendly subtitle shown on the Home list (e.g. "Johar Town · Today").
  String get subtitle {
    final dayText = formatRelativeDate(date);
    if (locationName != null && locationName!.trim().isNotEmpty) {
      return '${locationName!.trim()} · $dayText';
    }
    if (hasCoordinates) {
      return '$formattedCoordinates · $dayText';
    }
    return '${category.label} · $dayText';
  }
}

/// Format currency in Pakistani Rupees matching the wireframe ("Rs. 18,450").
String formatRs(double amount) {
  final formatter = NumberFormat('#,##0', 'en_US');
  return 'Rs. ${formatter.format(amount.round())}';
}

String formatRelativeDate(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(date.year, date.month, date.day);
  final diff = today.difference(target).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return DateFormat('d MMM').format(date);
}

String formatDateWithTime(DateTime date) {
  final dayText = formatRelativeDate(date);
  final timeText = DateFormat('h:mm a').format(date);
  return '$dayText, $timeText';
}
