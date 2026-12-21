import 'dart:ui' show Locale;

import 'package:flutter/material.dart' as m;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/app_prefs.dart';
import 'translations.dart';

class AppLanguage {
  const AppLanguage(this.code, this.name, this.nativeName);
  final String code;
  final String name;
  final String nativeName;
}

const supportedLanguages = <AppLanguage>[
  AppLanguage('en', 'English', 'English'),
  AppLanguage('hi', 'Hindi', 'हिन्दी'),
  AppLanguage('hi-Latn', 'Hinglish', 'Hinglish'),
  AppLanguage('kn', 'Kannada', 'ಕನ್ನಡ'),
];

/// Holds the active language code and translates UI strings.
class L10n {
  L10n._();
  static final L10n instance = L10n._();

  String _code = 'en';
  String get code => _code;
  Locale get locale => Locale(_code);

  static final Map<String, List<(RegExp, String)>> _templates = {};
  static final Map<String, String> _cache = {};

  Future<void> load() async {
    final saved = await AppPrefs.language();
    if (saved != null && supportedLanguages.any((l) => l.code == saved)) {
      _code = saved;
    }
  }

  Future<void> set(String code) async {
    if (code == _code) return;
    _code = code;
    _cache.clear();
    await AppPrefs.setLanguage(code);
  }

  static String tr(String text) {
    final lang = instance._code;
    if (lang == 'en' || text.trim().isEmpty) return text;
    final ck = '$lang|$text';
    final hit = _cache[ck];
    if (hit != null) return hit;
    final dict = switch (lang) {
      'hi' => hiStrings,
      'hi-Latn' => hinglishStrings,
      _ => knStrings,
    };
    final out = dict[text] ??
        dict[text.trim()] ??
        _fromTemplate(lang, dict, text) ??
        text;
    _cache[ck] = out;
    return out;
  }

  static String? _fromTemplate(
    String lang,
    Map<String, String> dict,
    String text,
  ) {
    final list = _templates.putIfAbsent(lang, () {
      final r = <(RegExp, String)>[];
      for (final e in dict.entries) {
        if (!e.key.contains('{0}')) continue;
        final pattern = RegExp.escape(e.key).replaceAllMapped(
          RegExp(r'\\\{(\d+)\\\}'),
          (_) => '(.+?)',
        );
        r.add((RegExp('^$pattern\$', dotAll: true), e.value));
      }
      r.sort((a, b) => b.$1.pattern.length.compareTo(a.$1.pattern.length));
      return r;
    });
    for (final (re, value) in list) {
      final match = re.firstMatch(text);
      if (match == null) continue;
      var s = value;
      for (var i = 1; i <= match.groupCount; i++) {
        s = s.replaceAll('{${i - 1}}', match.group(i) ?? '');
      }
      return s;
    }
    return null;
  }
}

class _Marker extends m.InheritedWidget {
  const _Marker({required this.code, required super.child});
  final String code;
  @override
  bool updateShouldNotify(_Marker old) => old.code != code;
}

/// Wraps the app so every [Text] rebuilds when the language changes.
class L10nHost extends m.StatelessWidget {
  const L10nHost({super.key, required this.code, required this.child});
  final String code;
  final m.Widget child;

  @override
  m.Widget build(m.BuildContext context) => _Marker(code: code, child: child);

  static void watch(m.BuildContext context) {
    context.dependOnInheritedWidgetOfExactType<_Marker>();
  }
}

final languageProvider = NotifierProvider<LanguageNotifier, String>(
  LanguageNotifier.new,
);

class LanguageNotifier extends Notifier<String> {
  @override
  String build() => L10n.instance.code;

  Future<void> set(String code) async {
    await L10n.instance.set(code);
    state = code;
  }
}

/// Drop-in replacement for Flutter's [m.Text] that translates its string.
class Text extends m.StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.textScaler,
    this.semanticsLabel,
    this.strutStyle,
    this.textWidthBasis,
    this.textDirection,
  }) : textSpan = null;

  const Text.rich(
    this.textSpan, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.textScaler,
    this.semanticsLabel,
    this.strutStyle,
    this.textWidthBasis,
    this.textDirection,
  }) : data = null;

  final String? data;
  final m.InlineSpan? textSpan;
  final m.TextStyle? style;
  final m.TextAlign? textAlign;
  final int? maxLines;
  final m.TextOverflow? overflow;
  final bool? softWrap;
  final m.TextScaler? textScaler;
  final String? semanticsLabel;
  final m.StrutStyle? strutStyle;
  final m.TextWidthBasis? textWidthBasis;
  final m.TextDirection? textDirection;

  @override
  m.Widget build(m.BuildContext context) {
    L10nHost.watch(context);
    if (textSpan != null) {
      return m.Text.rich(
        _translateSpan(textSpan!),
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
        softWrap: softWrap,
        textScaler: textScaler,
        semanticsLabel: semanticsLabel,
        strutStyle: strutStyle,
        textWidthBasis: textWidthBasis,
        textDirection: textDirection,
      );
    }
    return m.Text(
      L10n.tr(data ?? ''),
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
      textScaler: textScaler,
      semanticsLabel: semanticsLabel,
      strutStyle: strutStyle,
      textWidthBasis: textWidthBasis,
      textDirection: textDirection,
    );
  }

  static m.InlineSpan _translateSpan(m.InlineSpan span) {
    if (span is m.TextSpan) {
      return m.TextSpan(
        text: span.text == null ? null : L10n.tr(span.text!),
        children: span.children?.map(_translateSpan).toList(),
        style: span.style,
        recognizer: span.recognizer,
        semanticsLabel: span.semanticsLabel,
      );
    }
    return span;
  }
}
