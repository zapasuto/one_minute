import 'package:flutter/material.dart';

enum CompletionStampStyle { normal, comeback }

class CompletionStamp extends StatelessWidget {
  const CompletionStamp({
    super.key,
    required this.style,
    this.iconKey,
    this.size = 28,
    this.iconSize = 18,
  });

  final CompletionStampStyle style;
  final Key? iconKey;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final comeback = style == CompletionStampStyle.comeback;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: comeback
            ? colorScheme.secondaryContainer
            : colorScheme.primaryContainer,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(
        comeback ? Icons.replay_rounded : Icons.check,
        key: iconKey,
        size: iconSize,
        color: comeback
            ? colorScheme.onSecondaryContainer
            : colorScheme.onPrimaryContainer,
      ),
    );
  }
}
