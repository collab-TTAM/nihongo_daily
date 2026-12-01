import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/grammar_quiz.dart';

abstract interface class GrammarQuizRepository {
  Future<List<GrammarQuizEntry>> load(String level);
}

final class GrammarQuizContentUnavailable implements Exception {
  const GrammarQuizContentUnavailable(this.level);

  final String level;
}

final class BundledGrammarQuizRepository implements GrammarQuizRepository {
  BundledGrammarQuizRepository({
    Future<String> Function(String assetPath)? read,
  }) : _read = read ?? rootBundle.loadString;

  final Future<String> Function(String assetPath) _read;

  @override
  Future<List<GrammarQuizEntry>> load(String level) async {
    if (level == 'N4') throw GrammarQuizContentUnavailable(level);
    if (level != 'N5') {
      throw const FormatException('Unsupported grammar quiz level');
    }
    final source = await _read('assets/curriculum/n5/grammar.json');
    return decodeGrammarQuizEntries(source, expectedLevel: level);
  }
}

List<GrammarQuizEntry> decodeGrammarQuizEntries(
  String source, {
  required String expectedLevel,
}) {
  if (source.length > 8 * 1024 * 1024) {
    throw const FormatException('Oversized grammar source');
  }
  if (expectedLevel != 'N5' && expectedLevel != 'N4') {
    throw const FormatException('Unsupported grammar level');
  }

  final decoded = jsonDecode(source);
  if (decoded is! List<Object?> ||
      decoded.length > GrammarQuizBuilder.maxSourceEntries) {
    throw const FormatException('Expected a bounded grammar list');
  }

  const fields = {
    'id',
    'jlpt_level',
    'difficulty',
    'content_version',
    'is_active',
    'title',
    'pattern',
    'meaning_vi',
    'explanation_vi',
    'usage_notes_vi',
    'common_mistakes',
    'related_grammar_ids',
    'examples',
  };
  const exampleFields = {'sentence_ja', 'reading_ja', 'translation_vi'};
  final uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );
  final ids = <String>{};
  final entries = <GrammarQuizEntry>[];

  for (final value in decoded) {
    if (value is! Map<String, dynamic> ||
        value.length != fields.length ||
        fields.any((field) => !value.containsKey(field))) {
      throw const FormatException('Expected a known grammar object');
    }

    final id = _requiredGrammarText(value, 'id', 64);
    if (!uuid.hasMatch(id) || !ids.add(id)) {
      throw const FormatException('Invalid or duplicate grammar ID');
    }
    final level = _requiredGrammarText(value, 'jlpt_level', 8);
    final version = value['content_version'];
    final difficulty = value['difficulty'];
    final active = value['is_active'];
    if (level != expectedLevel ||
        version is! int ||
        version < 1 ||
        difficulty is! num ||
        !difficulty.isFinite ||
        difficulty < 0 ||
        difficulty > 1 ||
        active is! bool) {
      throw const FormatException('Invalid grammar metadata');
    }

    final related = _grammarTextList(
      value['related_grammar_ids'],
      field: 'related_grammar_ids',
      maximum: 64,
      maximumLength: 64,
      allowEmpty: true,
    );
    if (related.any((relatedId) => !uuid.hasMatch(relatedId))) {
      throw const FormatException('Invalid related grammar ID');
    }

    final rawExamples = value['examples'];
    if (rawExamples is! List || rawExamples.length > 12) {
      throw const FormatException('Invalid grammar examples');
    }
    final examples = <GrammarQuizExample>[];
    for (final rawExample in rawExamples) {
      if (rawExample is! Map<String, dynamic> ||
          rawExample.length != exampleFields.length ||
          exampleFields.any((field) => !rawExample.containsKey(field))) {
        throw const FormatException('Invalid grammar example');
      }
      examples.add(
        GrammarQuizExample(
          sentenceJa: _requiredGrammarText(rawExample, 'sentence_ja', 4000),
          readingJa: _requiredGrammarText(rawExample, 'reading_ja', 4000),
          translationVi: _requiredGrammarText(
            rawExample,
            'translation_vi',
            4000,
          ),
        ),
      );
    }

    entries.add(
      GrammarQuizEntry(
        id: id,
        jlptLevel: level,
        contentVersion: version,
        title: _requiredGrammarText(value, 'title', 512),
        pattern: _requiredGrammarText(value, 'pattern', 512),
        meaningVi: _requiredGrammarText(value, 'meaning_vi', 1024),
        explanationVi: _requiredGrammarText(value, 'explanation_vi', 4000),
        usageNotesVi: _grammarTextList(
          value['usage_notes_vi'],
          field: 'usage_notes_vi',
          maximum: 16,
          maximumLength: 1024,
          allowEmpty: true,
        ),
        commonMistakes: _grammarTextList(
          value['common_mistakes'],
          field: 'common_mistakes',
          maximum: 16,
          maximumLength: 1024,
          allowEmpty: true,
        ),
        examples: examples,
        isActive: active,
      ),
    );
  }

  return List.unmodifiable(entries);
}

String _requiredGrammarText(
  Map<String, dynamic> value,
  String field,
  int maximumLength,
) {
  final text = value[field];
  if (text is! String ||
      text.trim().isEmpty ||
      text.length > maximumLength) {
    throw FormatException('Invalid grammar field: $field');
  }
  return text;
}

List<String> _grammarTextList(
  Object? value, {
  required String field,
  required int maximum,
  required int maximumLength,
  required bool allowEmpty,
}) {
  if (value is! List || value.length > maximum) {
    throw FormatException('Invalid grammar list: $field');
  }
  final result = <String>[];
  for (final item in value) {
    if (item is! String ||
        item.trim().isEmpty ||
        item.length > maximumLength) {
      throw FormatException('Invalid grammar list item: $field');
    }
    result.add(item);
  }
  if (!allowEmpty && result.isEmpty) {
    throw FormatException('Empty grammar list: $field');
  }
  return List.unmodifiable(result);
}
