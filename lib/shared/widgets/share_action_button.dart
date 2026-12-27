import 'package:flutter/material.dart';

import '../constants/social_share_templates.dart';

class ShareActionButton extends StatelessWidget {
  const ShareActionButton({
    super.key,
    required this.shareText,
    this.label = 'Share',
  });

  final String shareText;
  final String label;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: () => copyShareText(context, text: shareText),
        icon: const Icon(Icons.share_outlined),
        label: Text(label),
      );
}
