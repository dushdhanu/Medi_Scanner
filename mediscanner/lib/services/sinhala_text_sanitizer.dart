/// Cleans and normalizes Sinhala Unicode text returned by AI models so that:
/// 1. Foreign Indic/Brahmic script bleed from lightweight LLMs (e.g. Bengali `লে`,
///    Hindi/Devanagari `ले`, Malayalam `ലേ`, Tamil `லெ`, etc. mixed into Sinhala
///    words like `ප්‍රলেපය`) is phonetically transliterated into pure Sinhala (`ප්‍රලේපය`).
/// 2. Decomposed Sinhala vowel signs (e.g. `ෙ` + `්` -> `ේ`, `ෙ` + `ා` + `්` -> `ෝ`)
///    are composed into canonical single Unicode code points.
/// 3. Unreadable archaic touching conjuncts (`බැඳි අකුරු`), stray ZWJ/ZWNJ,
///    and leaked non-Sinhala scripts (Myanmar, Thai, Khmer, Cyrillic, Arabic, CJK)
///    are cleaned up.
/// 4. Missing rakaransaya/yansaya joiners and common clinical Sinhala typos are fixed.
class SinhalaTextSanitizer {
  static final RegExp _hasSinhala = RegExp(r'[\u0D80-\u0DFF]');
  static final RegExp _hasIndicOrSpecial =
      RegExp(r'[\u0900-\u0DFF\u200C\u200D\uFFFD]');
  static final RegExp _hasForeignBrahmic = RegExp(r'[\u0900-\u0D7F]');

  // Foreign scripts that should never appear inside a Sinhala sentence
  static final RegExp _strayForeignScripts = RegExp(
    r'[\u0400-\u04FF\u0600-\u06FF\u0E00-\u0EFF\u0F00-\u0FFF\u1000-\u109F\u1780-\u17FF\u3040-\u30FF\u4E00-\u9FFF\uAC00-\uD7AF]+',
  );

  /// Standard ISCII/Unicode Brahmic offset table (codeUnit & 0x7F) shared by:
  /// Devanagari (0900), Bengali (0980), Gurmukhi (0A00), Gujarati (0A80),
  /// Oriya (0B00), Tamil (0B80), Telugu (0C00), Kannada (0C80), Malayalam (0D00).
  static const Map<int, String> _brahmicOffsetToSinhala = {
    0x01: '\u0D82', // candrabindu -> ං
    0x02: '\u0D82', // anusvara -> ං
    0x03: '\u0D83', // visarga -> ඃ
    // Independent vowels
    0x05: 'අ',
    0x06: 'ආ',
    0x07: 'ඉ',
    0x08: 'ඊ',
    0x09: 'උ',
    0x0A: 'ඌ',
    0x0B: 'ඍ',
    0x0E: 'එ',
    0x0F: 'ඒ',
    0x10: 'ඓ',
    0x12: 'ඔ',
    0x13: 'ඕ',
    0x14: 'ඖ',
    // Velar consonants
    0x15: 'ක',
    0x16: 'ඛ',
    0x17: 'ග',
    0x18: 'ඝ',
    0x19: 'ඞ',
    // Palatal consonants
    0x1A: 'ච',
    0x1B: 'ඡ',
    0x1C: 'ජ',
    0x1D: 'ඣ',
    0x1E: 'ඤ',
    // Retroflex consonants
    0x1F: 'ට',
    0x20: 'ඨ',
    0x21: 'ඩ',
    0x22: 'ඪ',
    0x23: 'ණ',
    // Dental consonants
    0x24: 'ත',
    0x25: 'ථ',
    0x26: 'ද',
    0x27: 'ධ',
    0x28: 'න',
    0x29: 'න', // Tamil nnna
    // Labial consonants
    0x2A: 'ප',
    0x2B: 'ඵ',
    0x2C: 'බ',
    0x2D: 'භ',
    0x2E: 'ම',
    // Sonorants & sibilants
    0x2F: 'ය',
    0x30: 'ර',
    0x31: 'ර', // Dravidian rra
    0x32: 'ල',
    0x33: 'ළ',
    0x34: 'ළ', // Tamil/Malayalam llla
    0x35: 'ව',
    0x36: 'ශ',
    0x37: 'ෂ',
    0x38: 'ස',
    0x39: 'හ',
    // Dependent vowel signs (matras)
    0x3E: '\u0DCF', // ා
    0x3F: '\u0DD2', // ි
    0x40: '\u0DD3', // ී
    0x41: '\u0DD4', // ු
    0x42: '\u0DD6', // ූ
    0x43: '\u0DD8', // ෘ
    0x44: '\u0DF2', // ෲ
    0x46: '\u0DD9', // ෙ (short e in Dravidian)
    0x47: '\u0DDA', // ේ (e/ee in Bengali/Devanagari/Dravidian)
    0x48: '\u0DDB', // ෛ
    0x4A: '\u0DDC', // ො (short o in Dravidian)
    0x4B: '\u0DDD', // ෝ (o/oo)
    0x4C: '\u0DDE', // ෞ
    0x4D: '\u0DCA', // ් (virama / halant)
  };

  /// Script-specific extra codepoints outside the shared ISCII offset table
  static const Map<int, String> _specialBrahmicToSinhala = {
    0x0964: '.', // Devanagari danda ।
    0x0965: '.', // Devanagari double danda ॥
    0x09CE: 'ත්', // Bengali khanda ta ৎ
    0x09DC: 'ඩ', // Bengali rra ড়
    0x09DD: 'ඪ', // Bengali rha ঢ়
    0x09DF: 'ය', // Bengali yya য়
    0x09F0: 'ර', // Bengali/Assamese ra ৰ
    0x09F1: 'ව', // Bengali/Assamese wa ৱ
    0x0958: 'ක', // Devanagari qa क़
    0x0959: 'ඛ', // Devanagari khha ख़
    0x095A: 'ග', // Devanagari ghha ग़
    0x095B: 'ජ', // Devanagari za ज़
    0x095C: 'ඩ', // Devanagari dddha ड़
    0x095D: 'ඪ', // Devanagari rha ढ़
    0x095E: 'ෆ', // Devanagari fa फ़
    0x095F: 'ය', // Devanagari yya य़
  };

  /// Transliterate any leaked Brahmic/Indic codepoints (U+0900..U+0D7F) to Sinhala
  static String _transliterateForeignBrahmic(String input) {
    final buf = StringBuffer();
    for (final code in input.runes) {
      if (code >= 0x0900 && code <= 0x0D7F) {
        final special = _specialBrahmicToSinhala[code];
        if (special != null) {
          buf.write(special);
          continue;
        }
        final off = code & 0x7F;
        // Indic digits (0x66..0x6F in each 0x80 block) -> ASCII 0..9
        if (off >= 0x66 && off <= 0x6F) {
          buf.writeCharCode(0x30 + (off - 0x66));
          continue;
        }
        final mapped = _brahmicOffsetToSinhala[off];
        if (mapped != null) {
          buf.write(mapped);
        }
        // Drop unmapped Indic punctuation/nukta/stress marks silently
      } else {
        buf.writeCharCode(code);
      }
    }
    return buf.toString();
  }

  /// Normalize a single Sinhala (or bilingual) string into clean modern Unicode.
  /// Pass [expectSinhala] = true for Sinhala-specific fields so even an entirely
  /// Bengali/Hindi-leaked word is converted to clean Sinhala.
  static String clean(String input, {bool expectSinhala = false}) {
    if (input.isEmpty) return input;
    // Fast skip for pure ASCII / English strings with no Indic or zero-width chars
    if (!expectSinhala && !_hasIndicOrSpecial.hasMatch(input)) {
      return input;
    }

    var s = input;

    // 1. Remove Unicode replacement chars and stray ZWNJ
    s = s.replaceAll('\uFFFD', '');
    s = s.replaceAll('\u200C', '');

    final isSinhalaContext = expectSinhala || _hasSinhala.hasMatch(s);

    // 2. Transliterate leaked Bengali/Devanagari/Malayalam/Tamil/etc. chars -> Sinhala
    if (isSinhalaContext && _hasForeignBrahmic.hasMatch(s)) {
      s = _transliterateForeignBrahmic(s);
    }

    // Remove stray non-Sinhala foreign scripts (Myanmar, Thai, Khmer, Cyrillic, Arabic, CJK)
    if (isSinhalaContext && _strayForeignScripts.hasMatch(s)) {
      s = s.replaceAll(_strayForeignScripts, '');
    }

    // If no Sinhala remains after cleaning, return now
    if (!_hasSinhala.hasMatch(s)) {
      return s;
    }

    // 3. Compose decomposed Sinhala vowel signs into canonical single codepoints
    // Order matters: longest combinations first!
    // ෙ + ා + ් -> ෝ (U+0DDD)
    s = s.replaceAll('\u0DD9\u0DCF\u0DCA', '\u0DDD');
    // ො + ් -> ෝ (U+0DDD)
    s = s.replaceAll('\u0DDC\u0DCA', '\u0DDD');
    // ේ + ා (from decomposed Bengali ে + া) -> ෝ (U+0DDD)
    s = s.replaceAll('\u0DDA\u0DCF', '\u0DDD');
    // ෙ + ා -> ො (U+0DDC)
    s = s.replaceAll('\u0DD9\u0DCF', '\u0DDC');
    // ෙ + ් -> ේ (U+0DDA)
    s = s.replaceAll('\u0DD9\u0DCA', '\u0DDA');
    // ෙ + ෙ -> ෛ (U+0DDB)
    s = s.replaceAll('\u0DD9\u0DD9', '\u0DDB');
    // ෙ + ෟ -> ෞ (U+0DDE)
    s = s.replaceAll('\u0DD9\u0DDF', '\u0DDE');

    // Remove accidental duplicate hal-lakuna (්්)
    s = s.replaceAll(RegExp(r'\u0DCA{2,}'), '\u0DCA');

    // 4. Remove unreadable archaic touching conjuncts (බැඳි අකුරු):
    // Keep ZWJ (U+200D) ONLY for standard Rakaransaya (් + ZWJ + ර) and Yansaya (් + ZWJ + ය).
    // Remove ZWJ before any other consonant (e.g. ල්‍ප -> ල්ප, ත්‍ව -> ත්ව, ද්‍ද -> ද්ද, න්‍ද -> න්ද).
    s = s.replaceAllMapped(
      RegExp(r'\u0DCA\u200D([^\u0DBB\u0DBA])'),
      (m) => '\u0DCA${m.group(1)}',
    );

    // Also remove any orphaned ZWJ not preceded by al-lakuna (U+0DCA)
    s = s.replaceAllMapped(
      RegExp(r'(?<!\u0DCA)\u200D'),
      (_) => '',
    );

    // Remove Repaya (ර + ් + ZWJ + consonant) -> modern clear ර් + consonant
    s = s.replaceAll('\u0DBB\u0DCA\u200D', '\u0DBB\u0DCA');

    // 5. Fix missing ZWJ in common Rakaransaya / Yansaya clinical words & AI typos
    const commonFixes = <String, String>{
      'ප්ර': 'ප්‍ර',
      'ද්ර': 'ද්‍ර',
      'ක්ර': 'ක්‍ර',
      'ශ්ර': 'ශ්‍ර',
      'ග්ර': 'ග්‍ර',
      'බ්ර': 'බ්‍ර',
      'ට්ර': 'ට්‍ර',
      'ඩ්ර': 'ඩ්‍ර',
      'ව්ය': 'ව්‍ය',
      'ද්ය': 'ද්‍ය',
      'ශ්ය': 'ශ්‍ය',
      'ධ්ය': 'ධ්‍ය',
      'සෞඛ්ය': 'සෞඛ්‍ය',
      'පත්ර': 'පත්‍ර',
      'මාත්ර': 'මාත්‍ර',
      'මූත්ර': 'මූත්‍ර',
      'ප්‍රලෙපය': 'ප්‍රලේපය',
      'ප්‍රළපය': 'ප්‍රලේපය',
      'ප්‍රළෙපය': 'ප්‍රලේපය',
      'ප්‍රළේපය': 'ප්‍රලේපය',
      'ප්‍රඏපය': 'ප්‍රලේපය',
      'ප්‍රඐපය': 'ප්‍රලේපය',
      'ලෙපය': 'ලේපය',
      'ආලෙපය': 'ආලේපය',
      'ආලෙප': 'ආලේප',
      'ඖෂද': 'ඖෂධ',
      'වෛදය': 'වෛද්‍ය',
      'බැද තබන්න': 'බැඳ තබන්න',
    };
    commonFixes.forEach((bad, good) {
      if (s.contains(bad)) {
        s = s.replaceAll(bad, good);
      }
    });

    // Replace archaic rarely-rendered Sinhala vowels ඏ (U+0D8F) / ඐ (U+0D90) if hallucinated
    s = s.replaceAll('\u0D8F', 'ලේ');
    s = s.replaceAll('\u0D90', 'ලේ');

    return s;
  }

  /// Helper for nullable strings
  static String? cleanNullable(String? input, {bool expectSinhala = false}) {
    if (input == null) return null;
    return clean(input, expectSinhala: expectSinhala);
  }

  static bool _isSinhalaKey(String key) {
    return key == 'sinhala' ||
        key.endsWith('Si') ||
        key == 'medicalDisclaimer';
  }

  /// Recursively sanitize every string value inside a decoded JSON Map/List,
  /// automatically enforcing Sinhala mode inside `sinhala` and `*Si` fields.
  static dynamic sanitizeJson(dynamic value, {bool expectSinhala = false}) {
    if (value is String) {
      return clean(value, expectSinhala: expectSinhala);
    }
    if (value is List) {
      return value
          .map((item) => sanitizeJson(item, expectSinhala: expectSinhala))
          .toList();
    }
    if (value is Map) {
      final result = <String, dynamic>{};
      value.forEach((k, v) {
        final key = k.toString();
        result[key] = sanitizeJson(
          v,
          expectSinhala: expectSinhala || _isSinhalaKey(key),
        );
      });
      return result;
    }
    return value;
  }
}
