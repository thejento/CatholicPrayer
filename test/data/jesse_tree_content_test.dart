import 'dart:convert';
import 'dart:io';

import 'package:crc/src/data/content_repository.dart';
import 'package:crc/src/domain/jesse_tree.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

/// The Jesse Tree's texts and passages are complete in every language (I-04).
void main() {
  final content = loadRealContent();
  final scripture = loadRealScripture();

  test('every figure has a name, reference, reflection and prayer in every language', () {
    final tree = content.jesseTree;
    for (final lang in contentLanguages) {
      expect(tree.title.hasLanguage(lang), isTrue, reason: lang);
      expect(tree.summary.hasLanguage(lang), isTrue, reason: lang);
      expect(tree.sections, hasLength(3));
      for (final s in tree.sections) {
        expect(s.heading.hasLanguage(lang) && s.text.hasLanguage(lang), isTrue, reason: lang);
      }
      for (final f in JesseFigure.values) {
        final text = tree.figure(f);
        for (final field in [text.name, text.reference, text.reflection, text.prayer]) {
          expect(field.hasLanguage(lang), isTrue, reason: '$lang ${f.slug}');
        }
      }
    }
  });

  test('the files list exactly the figures of the tree', () {
    for (final lang in contentLanguages) {
      final json = jsonDecode(
        File(ContentRepository.jessePath(lang)).readAsStringSync(),
      ) as Map<String, dynamic>;
      expect(
        (json['figures'] as Map).keys,
        unorderedEquals([for (final f in JesseFigure.values) f.slug]),
        reason: lang,
      );
    }
  });

  test('every figure has its passage, and the reference names its verses', () {
    for (final lang in contentLanguages) {
      for (final f in JesseFigure.values) {
        final passage = scripture.jessePassage(f, lang);
        expect(passage, isNotNull, reason: '$lang ${f.slug}');
        final reference = content.jesseTree.figure(f).reference.of(lang);
        final first = passage!.verses.first.number, last = passage.verses.last.number;
        expect(reference, endsWith('${passage.chapter}${lang == 'en' ? ':' : ','}$first-$last'));
      }
    }
  });

  test("God's name is rendered as the Lord, and each translation is credited", () {
    for (final lang in contentLanguages) {
      for (final f in JesseFigure.values) {
        final passage = scripture.jessePassage(f, lang)!;
        for (final v in passage.verses) {
          expect(v.text, isNot(matches(RegExp('Yahv|Yahw|Jehov'))), reason: '$lang ${f.slug}');
        }
      }
    }
    expect(scripture.jessePassage(JesseFigure.noah, 'es')!.source, contains('libre para el mundo'));
    expect(scripture.jessePassage(JesseFigure.mary, 'es')!.source, contains('Torres Amat'));
    expect(scripture.jessePassage(JesseFigure.noah, 'fr')!.source, contains('le Seigneur'));
    expect(scripture.jessePassage(JesseFigure.noah, 'en')!.source, contains('Douay-Rheims'));
  });
}
