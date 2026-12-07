import 'package:intl/intl.dart';

class AppValidators {
  const AppValidators._();

  static String? optionalCalendarDate(String? value, String message) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) return null;
    final format = DateFormat('yyyy-MM-dd', 'en');
    final parsed = format.tryParseStrict(input, true);
    return parsed != null && parsed.year > 0 && format.format(parsed) == input
        ? null
        : message;
  }

  static String? required(String? value, String message) {
    if (value == null || value.trim().isEmpty) {
      return message;
    }
    return null;
  }

  static String? email(String? value, String message) {
    if (value == null || value.trim().isEmpty) {
      return message;
    }
    final email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!email.hasMatch(value.trim())) {
      return message;
    }
    return null;
  }

  static String? password(String? value, String message) {
    if (value == null || value.length < 8) {
      return message;
    }
    return null;
  }

  static String? match(String? value, String? other, String message) {
    if (value != other) {
      return message;
    }
    return null;
  }

  static String? positiveNumber(String? value, String message) {
    final parsed = double.tryParse(value ?? '');
    if (parsed == null || parsed <= 0) {
      return message;
    }
    return null;
  }

  static String? positiveInt(String? value, String message) {
    final parsed = int.tryParse(value ?? '');
    if (parsed == null || parsed <= 0) {
      return message;
    }
    return null;
  }

  static String? optionalPositiveNumber(String? value, String message) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    return positiveNumber(value, message);
  }

  static String? optionalPositiveInt(String? value, String message) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    return positiveInt(value, message);
  }
}
