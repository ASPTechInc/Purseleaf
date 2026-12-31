import 'package:flutter_test/flutter_test.dart';
import 'package:purseleaf/data/currency.dart';

void main() {
  test('reads amounts with a full stop or a comma', () {
    expect(Money.parse('12', 'GBP'), 1200);
    expect(Money.parse(' 12.5 ', 'GBP'), 1250);
    expect(Money.parse('12,05', 'EUR'), 1205);
    expect(Money.parse('0.01', 'GBP'), 1);
    expect(Money.parse('12.345', 'KWD'), 12345);
    expect(Money.parse('500', 'JPY'), 500);
  });

  test('refuses anything that is not a positive amount', () {
    for (final text in [
      '',
      '0',
      '0.00',
      '-5',
      'NaN',
      'Infinity',
      '1e3',
      '1,200.50',
      '1.234',
      '.5',
      'ten',
      '1234567890123',
    ]) {
      expect(Money.parse(text, 'GBP'), isNull, reason: text);
    }
    expect(Money.parse('5.5', 'JPY'), isNull);
  });

  test('shows amounts with the symbol and decimals of the currency', () {
    expect(Money.format(120050, 'GBP'), '£1,200.50');
    expect(Money.format(-8000, 'EUR'), '-€80.00');
    expect(Money.format(500, 'JPY'), '¥500');
    expect(Money.format(12345, 'KWD'), contains('12.345'));
  });

  test('every currency survives being written and read', () {
    for (final currency in currencyNames.keys) {
      expect(
        Money.parse(Money.plain(123456789, currency), currency),
        123456789,
        reason: currency,
      );
      expect(Money.symbol(currency), isNotEmpty);
    }
  });
}
