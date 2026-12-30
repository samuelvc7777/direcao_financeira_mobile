abstract final class OnboardingNameFormatter {
  static String? extractFirstName(String? rawName) {
    if (rawName == null) {
      return null;
    }

    final trimmed = rawName.trim();
    if (trimmed.isEmpty ||
        trimmed.toLowerCase() == 'null' ||
        trimmed.contains('@')) {
      return null;
    }

    final firstToken = trimmed
        .split(RegExp(r'\s+'))
        .firstWhere((token) => token.isNotEmpty, orElse: () => '');

    if (firstToken.isEmpty || firstToken.toLowerCase() == 'null') {
      return null;
    }

    return firstToken;
  }

  static String formatWelcomeEyebrow(String? rawName) {
    final firstName = extractFirstName(rawName);
    if (firstName != null) {
      return 'BEM-VINDO, ${firstName.toUpperCase()}!';
    }
    return 'BEM-VINDO!';
  }
}
