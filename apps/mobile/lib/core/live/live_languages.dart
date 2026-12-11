const liveLangs = <String>['en', 'es', 'fr', 'zh'];

String normalizeLiveLang(String? input) {
  if (input == null) return '';
  final raw = input.trim().toLowerCase().replaceAll('_', '-');
  if (raw.isEmpty) return '';
  if (raw == 'english' || raw.startsWith('english')) return 'en';
  if (raw == 'spanish' || raw == 'espanol' || raw == 'español' || raw.startsWith('spanish')) return 'es';
  if (raw == 'french' || raw == 'francais' || raw == 'français' || raw.startsWith('french')) return 'fr';
  final base = raw.split('-').first;
  if (base == 'zh' ||
      raw.startsWith('zh') ||
      raw.contains('cmn') ||
      raw.contains('mandarin') ||
      raw.contains('chinese')) {
    return 'zh';
  }
  if (liveLangs.contains(base)) return base;
  return '';
}

String liveLangLabel(String? input) {
  switch (normalizeLiveLang(input)) {
    case 'es':
      return 'Spanish';
    case 'fr':
      return 'French';
    case 'zh':
      return 'Mandarin';
    case 'en':
    default:
      return 'English';
  }
}

String liveLangShortLabel(String? input) {
  switch (normalizeLiveLang(input)) {
    case 'es':
      return 'ES';
    case 'fr':
      return 'FR';
    case 'zh':
      return 'ZH';
    case 'en':
    default:
      return 'EN';
  }
}

String speechLocaleForLang(String? input) {
  switch (normalizeLiveLang(input)) {
    case 'es':
      return 'es_ES';
    case 'fr':
      return 'fr_FR';
    case 'zh':
      return 'zh_CN';
    case 'en':
    default:
      return 'en_US';
  }
}

bool needsLiveTranslation(String? source, String? target) {
  final from = normalizeLiveLang(source);
  final to = normalizeLiveLang(target);
  if (to.isEmpty) return false;
  if (from.isEmpty) return true;
  return from != to;
}
