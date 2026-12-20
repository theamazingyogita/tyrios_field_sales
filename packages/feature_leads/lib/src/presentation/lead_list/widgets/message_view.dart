import 'package:flutter/material.dart';

class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.message,
    this.buttonText,
    this.onPressed,
  });

  final String message;
  final String? buttonText;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        const SizedBox(height: 120),
        Text(message, textAlign: TextAlign.center),
        if (buttonText != null) ...[
          const SizedBox(height: 16),
          Center(
            child: FilledButton(onPressed: onPressed, child: Text(buttonText!)),
          ),
        ],
      ],
    );
  }
}
