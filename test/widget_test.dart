import 'package:expense_tracker/models/expense.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Expense model', () {
    test('serializes to and from SQLite map accurately', () {
      final now = DateTime(2026, 12, 17, 13, 20);
      final original = Expense(
        id: 7,
        title: 'Lunch with friends',
        amount: 1250,
        category: ExpenseCategory.food,
        date: now,
        receiptPath: '/tmp/receipt_1.jpg',
        locationName: 'Johar Town, Multan',
        latitude: 30.1575,
        longitude: 71.5249,
      );

      final restored = Expense.fromMap(original.toMap());

      expect(restored.id, 7);
      expect(restored.title, 'Lunch with friends');
      expect(restored.amount, 1250);
      expect(restored.category, ExpenseCategory.food);
      expect(restored.date, now);
      expect(restored.receiptPath, '/tmp/receipt_1.jpg');
      expect(restored.locationName, 'Johar Town, Multan');
      expect(restored.latitude, 30.1575);
      expect(restored.longitude, 71.5249);
      expect(restored.hasCoordinates, isTrue);
      expect(restored.formattedCoordinates, '30.1575° N, 71.5249° E');
    });

    test('formats PKR currency with comma separators', () {
      expect(formatRs(18450), 'Rs. 18,450');
      expect(formatRs(850), 'Rs. 850');
      expect(formatRs(30000), 'Rs. 30,000');
    });
  });
}
