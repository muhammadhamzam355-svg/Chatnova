abstract final class UsernamePolicy {
  static final RegExp _pattern = RegExp(r'^[a-z0-9_]{3,20}$');
  static String normalize(String input) => input.trim().toLowerCase().replaceAll('@', '');
  static bool isValid(String input) => _pattern.hasMatch(normalize(input));
}
