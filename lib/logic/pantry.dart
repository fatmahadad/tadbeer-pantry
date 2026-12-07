/// The rules for a pantry: what is in it, when it goes off, and what to eat
/// first.
library;

DateTime dateOnly(DateTime day) => DateTime(day.year, day.month, day.day);

enum Urgency { expired, today, soon, thisWeek, later }

class Item {
  Item({
    required this.id,
    required this.name,
    required DateTime expiresOn,
    this.quantity = 1,
  }) : expiresOn = dateOnly(expiresOn);

  final String id;
  final String name;
  final DateTime expiresOn;
  final int quantity;

  /// Days until this goes off. Negative once it has passed.
  int daysLeft(DateTime today) =>
      expiresOn.difference(dateOnly(today)).inDays;

  Urgency urgency(DateTime today) {
    final int left = daysLeft(today);
    if (left < 0) return Urgency.expired;
    if (left == 0) return Urgency.today;
    if (left <= 3) return Urgency.soon;
    if (left <= 7) return Urgency.thisWeek;
    return Urgency.later;
  }

  Item withQuantity(int next) => Item(
        id: id,
        name: name,
        expiresOn: expiresOn,
        quantity: next,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'expiresOn': expiresOn.toIso8601String(),
        'quantity': quantity,
      };

  static Item fromJson(Map<String, dynamic> json) => Item(
        id: json['id'] as String,
        name: json['name'] as String,
        expiresOn: DateTime.parse(json['expiresOn'] as String),
        quantity: json['quantity'] as int,
      );
}

class Pantry {
  Pantry({List<Item> items = const <Item>[]})
      : items = List<Item>.unmodifiable(items);

  final List<Item> items;

  int _rank(Item item, DateTime today) {
    switch (item.urgency(today)) {
      case Urgency.expired:
        return 0;
      case Urgency.today:
        return 1;
      case Urgency.soon:
        return 2;
      case Urgency.thisWeek:
        return 3;
      case Urgency.later:
        return 4;
    }
  }

  /// What to deal with first: the ones already gone, then today, then the next
  /// few days, then the rest by date.
  List<Item> byUrgency(DateTime today) {
    final List<Item> sorted = List<Item>.of(items);
    sorted.sort((Item a, Item b) {
      final int byRank = _rank(a, today).compareTo(_rank(b, today));
      if (byRank != 0) return byRank;
      final int byDate = a.expiresOn.compareTo(b.expiresOn);
      if (byDate != 0) return byDate;
      return a.name.compareTo(b.name);
    });
    return sorted;
  }

  int countOf(Urgency urgency, DateTime today) =>
      items.where((Item item) => item.urgency(today) == urgency).length;

  /// Everything that goes off within [days] days from today, today included,
  /// and anything already expired.
  List<Item> expiringWithin(int days, DateTime today) => byUrgency(today)
      .where((Item item) => item.daysLeft(today) <= days)
      .toList();

  Pantry add(Item item) => Pantry(items: <Item>[...items, item]);

  Pantry remove(String id) =>
      Pantry(items: items.where((Item item) => item.id != id).toList());

  /// Take [amount] out of an item. When nothing is left it comes off the list.
  Pantry use(String id, {int amount = 1}) {
    final List<Item> next = <Item>[];
    for (final Item item in items) {
      if (item.id != id) {
        next.add(item);
        continue;
      }
      final int left = item.quantity - amount;
      if (left > 0) next.add(item.withQuantity(left));
    }
    return Pantry(items: next);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'items': <Map<String, dynamic>>[
          for (final Item item in items) item.toJson(),
        ],
      };

  static Pantry fromJson(Map<String, dynamic> json) {
    final List<dynamic> rows = (json['items'] as List<dynamic>?) ?? <dynamic>[];
    return Pantry(
      items: <Item>[
        for (final dynamic row in rows) Item.fromJson(row as Map<String, dynamic>),
      ],
    );
  }
}
