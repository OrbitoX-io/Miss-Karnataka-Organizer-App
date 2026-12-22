import 'package:flutter/foundation.dart';

@immutable
class CountryDialCode {
  const CountryDialCode({
    required this.isoCode,
    required this.name,
    required this.dialCode,
    required this.flag,
    required this.minDigits,
    required this.maxDigits,
  });

  final String isoCode;
  final String name;
  final String dialCode;
  final String flag;
  final int minDigits;
  final int maxDigits;

  static const CountryDialCode india = CountryDialCode(
    isoCode: 'IN',
    name: 'India',
    dialCode: '+91',
    flag: '🇮🇳',
    minDigits: 10,
    maxDigits: 10,
  );

  static const List<CountryDialCode> supported = [
    india,
    CountryDialCode(
      isoCode: 'US',
      name: 'United States',
      dialCode: '+1',
      flag: '🇺🇸',
      minDigits: 10,
      maxDigits: 10,
    ),
    CountryDialCode(
      isoCode: 'GB',
      name: 'United Kingdom',
      dialCode: '+44',
      flag: '🇬🇧',
      minDigits: 10,
      maxDigits: 11,
    ),
    CountryDialCode(
      isoCode: 'AE',
      name: 'UAE',
      dialCode: '+971',
      flag: '🇦🇪',
      minDigits: 9,
      maxDigits: 9,
    ),
    CountryDialCode(
      isoCode: 'SG',
      name: 'Singapore',
      dialCode: '+65',
      flag: '🇸🇬',
      minDigits: 8,
      maxDigits: 8,
    ),
    CountryDialCode(
      isoCode: 'AU',
      name: 'Australia',
      dialCode: '+61',
      flag: '🇦🇺',
      minDigits: 9,
      maxDigits: 9,
    ),
    CountryDialCode(
      isoCode: 'CA',
      name: 'Canada',
      dialCode: '+1',
      flag: '🇨🇦',
      minDigits: 10,
      maxDigits: 10,
    ),
    CountryDialCode(
      isoCode: 'DE',
      name: 'Germany',
      dialCode: '+49',
      flag: '🇩🇪',
      minDigits: 10,
      maxDigits: 11,
    ),
  ];
}

class PhoneNumberUtils {
  const PhoneNumberUtils._();

  static final RegExp e164Pattern = RegExp(r'^\+[1-9]\d{6,14}$');

  /// Extracts digits only from a user-entered string.
  static String digitsOnly(String raw) => raw.replaceAll(RegExp(r'\D'), '');

  /// Normalizes a local number + selected country into E.164 (or returns trimmed +E.164 if already prefixed).
  static String normalizeToE164({
    required String rawInput,
    CountryDialCode country = CountryDialCode.india,
  }) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('+')) {
      return '+${digitsOnly(trimmed)}';
    }
    var digits = digitsOnly(trimmed);
    if (country.isoCode == 'IN' && digits.length == 11 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    return '${country.dialCode}$digits';
  }

  /// Validates a raw phone number against the selected country or E.164 bounds.
  static String? validate({
    required String rawInput,
    CountryDialCode country = CountryDialCode.india,
  }) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      return 'Enter your mobile number.';
    }
    if (trimmed.startsWith('+')) {
      final normalized = '+${digitsOnly(trimmed)}';
      if (!e164Pattern.hasMatch(normalized)) {
        return 'Enter a valid international number (e.g., +919876543210).';
      }
      return null;
    }
    var digits = digitsOnly(trimmed);
    if (country.isoCode == 'IN' && digits.length == 11 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    if (digits.length < country.minDigits || digits.length > country.maxDigits) {
      if (country.minDigits == country.maxDigits) {
        return 'Enter a valid ${country.minDigits}-digit ${country.name} mobile number.';
      }
      return 'Enter a valid ${country.minDigits}–${country.maxDigits}-digit mobile number.';
    }
    if (country.isoCode == 'IN' && !RegExp(r'^[6-9]').hasMatch(digits)) {
      return 'Enter a valid Indian mobile number starting with 6–9.';
    }
    final e164 = '${country.dialCode}$digits';
    if (!e164Pattern.hasMatch(e164)) {
      return 'Enter a valid mobile number.';
    }
    return null;
  }

  /// Masks an E.164 phone number for UI display (e.g. `+91 ••••••3210`).
  static String maskPhone(String? e164) {
    final raw = e164?.trim() ?? '';
    if (raw.isEmpty) return '';
    if (raw.length <= 4) return raw;
    final tail = raw.substring(raw.length - 4);
    final prefixEnd = raw.startsWith('+91')
        ? 3
        : raw.startsWith('+1')
            ? 2
            : (raw.length > 7 ? 3 : 0);
    final prefix = raw.substring(0, prefixEnd);
    final maskLen = (raw.length - prefixEnd - 4).clamp(4, 8);
    return '$prefix ${'•' * maskLen}$tail';
  }

  /// Masks an email address for UI display (e.g. `an•••a@example.com`).
  static String maskEmail(String? email) {
    final raw = email?.trim() ?? '';
    final atIndex = raw.indexOf('@');
    if (atIndex <= 0) return raw;
    final local = raw.substring(0, atIndex);
    final domain = raw.substring(atIndex);
    if (local.length <= 2) {
      return '${local[0]}•••$domain';
    }
    return '${local.substring(0, 2)}•••${local.substring(local.length - 1)}$domain';
  }
}
