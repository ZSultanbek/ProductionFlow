/// The API's field rules (docs/api.md), checked beside the field before any
/// request is sent. Each returns the message, or null when the value is fine.
abstract final class AuthValidators {
  static String? name(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter your name';
    if (text.length > 80) return 'At most 80 characters';
    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter your email';
    if (!text.contains('@')) return 'This is not an email address';
    return null;
  }

  /// Signing in: any password may be the right one, so only "empty" is wrong.
  static String? password(String? value) =>
      (value ?? '').isEmpty ? 'Enter your password' : null;

  /// Creating an account: the API accepts 8 to 72 bytes.
  static String? newPassword(String? value) =>
      (value ?? '').length < 8 ? 'At least 8 characters' : null;
}
