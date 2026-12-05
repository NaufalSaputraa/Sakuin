import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuin_app/features/chat/presentation/widgets/chat_markdown_text.dart';

void main() {
  group('parseMarkdownSpans', () {
    const baseStyle = TextStyle(fontSize: 14);

    test('parses plain text without formatting', () {
      final spans = parseMarkdownSpans('Halo Sakuin', baseStyle);
      expect(spans.length, 1);
      expect(spans.first.text, 'Halo Sakuin');
      expect(spans.first.style?.fontWeight, isNull);
    });

    test('parses bold and italic spans cleanly without leaving asterisks', () {
      final spans = parseMarkdownSpans(
        'Total: **Rp 50.000** (*gopay*) hari ini',
        baseStyle,
      );
      expect(spans.map((s) => s.text).join(), 'Total: Rp 50.000 (gopay) hari ini');
      final boldSpan = spans.firstWhere((s) => s.text == 'Rp 50.000');
      expect(boldSpan.style?.fontWeight, FontWeight.bold);
      final italicSpan = spans.firstWhere((s) => s.text == 'gopay');
      expect(italicSpan.style?.fontStyle, FontStyle.italic);
    });
  });
}
