import 'package:flutter_test/flutter_test.dart';
import 'package:tadbeer_pantry/logic/pantry.dart';

Item item({
  String id = 'i1',
  String name = 'لبن',
  DateTime? expires,
  int quantity = 1,
}) =>
    Item(id: id, name: name, expiresOn: expires ?? DateTime(2026, 12, 10), quantity: quantity);

void main() {
  final DateTime today = DateTime(2026, 12, 7);

  test('days left counts from today', () {
    expect(item(expires: DateTime(2026, 12, 10)).daysLeft(today), 3);
    expect(item(expires: DateTime(2026, 12, 7, 22)).daysLeft(today), 0);
    expect(item(expires: DateTime(2026, 12, 1)).daysLeft(today), -6);
  });

  test('urgency splits expired, today, the next three days, the week, later', () {
    expect(item(expires: DateTime(2026, 12, 1)).urgency(today), Urgency.expired);
    expect(item(expires: DateTime(2026, 12, 7)).urgency(today), Urgency.today);
    expect(item(expires: DateTime(2026, 12, 9)).urgency(today), Urgency.soon);
    expect(item(expires: DateTime(2026, 12, 14)).urgency(today), Urgency.thisWeek);
    expect(item(expires: DateTime(2027, 1, 20)).urgency(today), Urgency.later);
  });

  test('the list puts expired first, then the nearest date', () {
    final Pantry pantry = Pantry(items: <Item>[
      item(id: 'later', name: 'رز', expires: DateTime(2027, 3, 1)),
      item(id: 'soon', name: 'جبنة', expires: DateTime(2026, 12, 9)),
      item(id: 'expired', name: 'خيار', expires: DateTime(2026, 12, 2)),
      item(id: 'today', name: 'عيش', expires: DateTime(2026, 12, 7)),
    ]);
    expect(pantry.byUrgency(today).map((Item i) => i.id).toList(),
        <String>['expired', 'today', 'soon', 'later']);
  });

  test('the same date falls back to the name', () {
    final Pantry pantry = Pantry(items: <Item>[
      item(id: 'b', name: 'ب', expires: DateTime(2026, 12, 9)),
      item(id: 'a', name: 'أ', expires: DateTime(2026, 12, 9)),
    ]);
    expect(pantry.byUrgency(today).map((Item i) => i.name).toList(),
        <String>['أ', 'ب']);
  });

  test('counts split the pantry by urgency', () {
    final Pantry pantry = Pantry(items: <Item>[
      item(id: '1', expires: DateTime(2026, 12, 1)),
      item(id: '2', expires: DateTime(2026, 12, 7)),
      item(id: '3', expires: DateTime(2026, 12, 9)),
      item(id: '4', expires: DateTime(2026, 12, 14)),
      item(id: '5', expires: DateTime(2027, 2, 1)),
    ]);
    expect(pantry.countOf(Urgency.expired, today), 1);
    expect(pantry.countOf(Urgency.today, today), 1);
    expect(pantry.countOf(Urgency.soon, today), 1);
    expect(pantry.countOf(Urgency.thisWeek, today), 1);
    expect(pantry.countOf(Urgency.later, today), 1);
  });

  test('what goes off within a few days includes what already has', () {
    final Pantry pantry = Pantry(items: <Item>[
      item(id: 'expired', expires: DateTime(2026, 12, 1)),
      item(id: 'soon', expires: DateTime(2026, 12, 9)),
      item(id: 'week', expires: DateTime(2026, 12, 14)),
      item(id: 'later', expires: DateTime(2027, 2, 1)),
    ]);
    expect(pantry.expiringWithin(3, today).map((Item i) => i.id).toList(),
        <String>['expired', 'soon']);
    expect(pantry.expiringWithin(7, today).length, 3);
  });

  test('adding and removing leaves the old pantry alone', () {
    final Pantry empty = Pantry();
    final Pantry one = empty.add(item());
    expect(empty.items.length, 0);
    expect(one.items.length, 1);
    expect(one.remove('i1').items.length, 0);
  });

  test('using one takes one off the quantity', () {
    final Pantry pantry = Pantry(items: <Item>[item(quantity: 3)]);
    final Pantry next = pantry.use('i1');
    expect(next.items.single.quantity, 2);
    expect(pantry.items.single.quantity, 3);
  });

  test('using the last one takes the item off the list', () {
    final Pantry pantry = Pantry(items: <Item>[item(quantity: 1), item(id: 'i2', name: 'عيش')]);
    final Pantry next = pantry.use('i1');
    expect(next.items.length, 1);
    expect(next.items.single.id, 'i2');
  });

  test('using more than there is still removes the item', () {
    final Pantry pantry = Pantry(items: <Item>[item(quantity: 2)]);
    expect(pantry.use('i1', amount: 5).items, isEmpty);
  });

  test('a pantry survives a round trip through json', () {
    final Pantry pantry = Pantry(items: <Item>[
      item(id: 'a', name: 'لبن', expires: DateTime(2026, 12, 9), quantity: 4),
      item(id: 'b', name: 'رز', expires: DateTime(2027, 5, 1)),
    ]);
    final Pantry back = Pantry.fromJson(pantry.toJson());
    expect(back.items.length, 2);
    expect(back.items.first.expiresOn, DateTime(2026, 12, 9));
    expect(back.items.first.quantity, 4);
    expect(back.items.last.name, 'رز');
  });
}
