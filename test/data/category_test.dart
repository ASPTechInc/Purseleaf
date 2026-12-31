import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:purseleaf/data/category.dart';

import '../helpers.dart';

void main() {
  late Box<String> box;
  late Categories categories;

  setUp(() async {
    box = await memoryBox(Categories.boxName);
    categories = Categories(box);
  });
  tearDown(Hive.close);

  test('starts with the built-in categories', () {
    expect(categories.all, hasLength(11));
    expect(categories.changed, isEmpty);
    expect(categories.byId('food').name, 'Food');
    expect(categories.byId('deleted on another phone').id, Categories.otherId);
  });

  test('keeps new, renamed, hidden and limited categories', () async {
    await categories.save(Category(id: 'food', name: 'Groceries'));
    await categories.save(
      Category(
        name: 'Pets',
        icon: 'pet',
        isHidden: true,
        limit: const Limit(5050, 'EUR'),
      ),
    );

    final read = Categories(box);
    expect(read.all.first.name, 'Groceries');
    final pets = read.all.last;
    expect(pets.name, 'Pets');
    expect(pets.icon, 'pet');
    expect(pets.isHidden, isTrue);
    expect(pets.limit!.minorUnits, 5050);
    expect(pets.limit!.currency, 'EUR');
    expect(read.all, hasLength(12));
  });

  test('finds names that are taken', () {
    expect(categories.isNameTaken(' FOOD '), isTrue);
    expect(categories.isNameTaken('Food', except: 'food'), isFalse);
    expect(categories.isNameTaken('Pets'), isFalse);
  });

  test('merging does not undo changes', () async {
    await categories.save(Category(id: 'food', name: 'Groceries'));
    await categories.merge([
      Category(id: 'food', name: 'Old name'),
      Category(id: 'home', name: 'Flat'),
    ]);
    expect(categories.byId('food').name, 'Groceries');
    expect(categories.byId('home').name, 'Flat');
  });

  test('refuses invalid data', () {
    final valid = Category(id: 'a', name: 'A').toJson();
    expect(Category.fromJson(valid).name, 'A');
    for (final change in [
      {'id': ''},
      {'name': ' '},
      {'icon': 1},
      {'hidden': 'no'},
      {'limit': 5},
      {
        'limit': {'amount': '0', 'currency': 'GBP'},
      },
      {
        'limit': {'amount': '5', 'currency': 'XXX'},
      },
    ]) {
      expect(
        () => Category.fromJson({...valid, ...change}),
        throwsFormatException,
        reason: '$change',
      );
    }
  });
}
