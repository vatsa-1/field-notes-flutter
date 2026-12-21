import 'dart:math';

enum Outcome {
  orderTaken('Order taken'),
  followUp('Follow-up needed'),
  noOrder('No order today'),
  shopClosed('Shop closed');

  const Outcome(this.label);
  final String label;
}

class Visit {
  const Visit({
    required this.id,
    required this.shop,
    required this.outcome,
    required this.note,
    required this.createdAt,
    this.syncedAt,
    this.attempts = 0,
    this.nextAttemptAt,
    this.error,
  });

  factory Visit.create(
    String shop,
    Outcome outcome,
    String note,
    DateTime now,
  ) {
    final shopError = validateShop(shop);
    final noteError = validateNote(note);
    if (shopError != null || noteError != null) {
      throw ArgumentError(shopError ?? noteError);
    }
    final random = Random.secure();
    final id = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return Visit(
      id: id,
      shop: shop.trim(),
      outcome: outcome,
      note: note.trim(),
      createdAt: now,
    );
  }

  final String id, shop, note;
  final Outcome outcome;
  final DateTime createdAt;
  final DateTime? syncedAt, nextAttemptAt;
  final int attempts;
  final String? error;
  bool get isSynced => syncedAt != null;
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String? validateShop(String? value) {
  if (value == null || value.trim().isEmpty) return 'Enter the shop name';
  if (value.trim().length > 100) return 'Use 100 characters or fewer';
  return null;
}

String? validateNote(String? value) =>
    (value?.trim().length ?? 0) > 1000 ? 'Use 1,000 characters or fewer' : null;
