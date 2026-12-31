import 'package:intl/intl.dart';

/// The currencies offered in the application, by ISO 4217 code.
const Map<String, String> currencyNames = {
  'AED': 'UAE dirham',
  'ARS': 'Argentine peso',
  'AUD': 'Australian dollar',
  'BBD': 'Barbadian dollar',
  'BDT': 'Bangladeshi taka',
  'BGN': 'Bulgarian lev',
  'BRL': 'Brazilian real',
  'CAD': 'Canadian dollar',
  'CHF': 'Swiss franc',
  'CLP': 'Chilean peso',
  'CNY': 'Chinese yuan',
  'COP': 'Colombian peso',
  'CZK': 'Czech koruna',
  'DKK': 'Danish krone',
  'EGP': 'Egyptian pound',
  'EUR': 'Euro',
  'GBP': 'British pound',
  'GHS': 'Ghanaian cedi',
  'GYD': 'Guyanese dollar',
  'HKD': 'Hong Kong dollar',
  'HUF': 'Hungarian forint',
  'IDR': 'Indonesian rupiah',
  'ILS': 'Israeli new shekel',
  'INR': 'Indian rupee',
  'ISK': 'Icelandic króna',
  'JMD': 'Jamaican dollar',
  'JOD': 'Jordanian dinar',
  'JPY': 'Japanese yen',
  'KES': 'Kenyan shilling',
  'KRW': 'South Korean won',
  'KWD': 'Kuwaiti dinar',
  'LKR': 'Sri Lankan rupee',
  'MAD': 'Moroccan dirham',
  'MXN': 'Mexican peso',
  'MYR': 'Malaysian ringgit',
  'NGN': 'Nigerian naira',
  'NOK': 'Norwegian krone',
  'NPR': 'Nepalese rupee',
  'NZD': 'New Zealand dollar',
  'PEN': 'Peruvian sol',
  'PHP': 'Philippine peso',
  'PKR': 'Pakistani rupee',
  'PLN': 'Polish złoty',
  'QAR': 'Qatari riyal',
  'RON': 'Romanian leu',
  'RSD': 'Serbian dinar',
  'SAR': 'Saudi riyal',
  'SEK': 'Swedish krona',
  'SGD': 'Singapore dollar',
  'THB': 'Thai baht',
  'TND': 'Tunisian dinar',
  'TRY': 'Turkish lira',
  'TTD': 'Trinidad and Tobago dollar',
  'TWD': 'New Taiwan dollar',
  'TZS': 'Tanzanian shilling',
  'UAH': 'Ukrainian hryvnia',
  'UGX': 'Ugandan shilling',
  'USD': 'US dollar',
  'UYU': 'Uruguayan peso',
  'VND': 'Vietnamese đồng',
  'XAF': 'Central African CFA franc',
  'XCD': 'East Caribbean dollar',
  'XOF': 'West African CFA franc',
  'ZAR': 'South African rand',
  'ZMW': 'Zambian kwacha',
};

/// Amounts are whole numbers of a currency's smallest unit (pence, cents), so
/// adding them up never causes rounding errors.
abstract final class Money {
  static int decimals(String currency) => switch (currency) {
    'CLP' || 'ISK' || 'JPY' || 'KRW' || 'UGX' || 'VND' || 'XAF' || 'XOF' => 0,
    'JOD' || 'KWD' || 'TND' => 3,
    _ => 2,
  };

  static int _scale(String currency) => switch (decimals(currency)) {
    0 => 1,
    3 => 1000,
    _ => 100,
  };

  static String symbol(String currency) =>
      NumberFormat.simpleCurrency(name: currency).currencySymbol;

  /// For people to read, e.g. `-£1,200.50`.
  static String format(int minorUnits, String currency) {
    final name = symbol(currency);
    return NumberFormat.currency(
      name: currency,
      // Keep a code such as "KES" apart from the number.
      symbol: name.length > 2 ? '$name\u00A0' : name,
      decimalDigits: decimals(currency),
    ).format(minorUnits / _scale(currency));
  }

  /// For charts, e.g. `£1.2K`.
  static String short(int minorUnits, String currency) =>
      NumberFormat.compactCurrency(
        name: currency,
        symbol: symbol(currency),
        decimalDigits: minorUnits < 1000 * _scale(currency) ? 0 : 1,
      ).format(minorUnits / _scale(currency));

  /// For files and text fields, e.g. `1200.50`.
  static String plain(int minorUnits, String currency) =>
      (minorUnits / _scale(currency)).toStringAsFixed(decimals(currency));

  /// Why [text] is not an amount in [currency] or null if it is one.
  static String? problem(String text, String currency) {
    if (parse(text, currency) != null) return null;
    final digits = decimals(currency);
    return digits == 0
        ? 'Enter a whole number above zero'
        : 'Enter an amount above zero, with up to $digits decimals';
  }

  /// Reads a positive amount written with a full stop or a comma as the decimal
  /// separator. Returns null if it is not one or has too many decimals.
  static int? parse(String text, String currency) {
    // No more than twelve digits, which a browser can still count exactly.
    final match = RegExp(r'^(\d{1,12})(?:[.,](\d*))?$').firstMatch(text.trim());
    final digits = decimals(currency);
    final fraction = match?[2] ?? '';
    if (match == null || fraction.length > digits) return null;
    final value = int.parse(match[1]! + fraction.padRight(digits, '0'));
    return value > 0 ? value : null;
  }
}
