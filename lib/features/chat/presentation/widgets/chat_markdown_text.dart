import 'package:flutter/material.dart';

/// Parses inline `**bold**` and `*italic*` markers into styled [TextSpan]s.
List<TextSpan> parseMarkdownSpans(String text, TextStyle baseStyle) {
  final spans = <TextSpan>[];
  final pattern = RegExp(r'\*\*(.+?)\*\*|\*(.+?)\*', dotAll: true);
  int currentIndex = 0;

  for (final match in pattern.allMatches(text)) {
    if (match.start > currentIndex) {
      spans.add(TextSpan(
        text: text.substring(currentIndex, match.start),
        style: baseStyle,
      ));
    }

    final boldText = match.group(1);
    final italicText = match.group(2);
    if (boldText != null) {
      spans.add(TextSpan(
        text: boldText,
        style: baseStyle.copyWith(fontWeight: FontWeight.bold),
      ));
    } else if (italicText != null) {
      spans.add(TextSpan(
        text: italicText,
        style: baseStyle.copyWith(fontStyle: FontStyle.italic),
      ));
    }
    currentIndex = match.end;
  }

  if (currentIndex < text.length) {
    spans.add(TextSpan(
      text: text.substring(currentIndex),
      style: baseStyle,
    ));
  }

  return spans.isEmpty ? [TextSpan(text: text, style: baseStyle)] : spans;
}

class ChatMarkdownText extends StatelessWidget {
  final String text;
  final TextStyle style;

  const ChatMarkdownText({
    super.key,
    required this.text,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: parseMarkdownSpans(text, style),
      ),
    );
  }
}
