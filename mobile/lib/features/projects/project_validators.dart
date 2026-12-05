/// The API's rule for a project name (docs/api.md): 1 to 120 characters.
abstract final class ProjectValidators {
  static String? name(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Give the project a name';
    if (text.length > 120) return 'At most 120 characters';
    return null;
  }
}
