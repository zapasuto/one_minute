import 'package:flutter/material.dart';
import 'package:one_minute/content/privacy_policy.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(PrivacyPolicyContent.title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(PrivacyPolicyContent.intro),
            const SizedBox(height: 24),
            for (final section in PrivacyPolicyContent.sections) ...[
              Text(
                section.heading,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (final paragraph in section.paragraphs) ...[
                Text(paragraph),
                const SizedBox(height: 8),
              ],
              for (final bullet in section.bullets) ...[
                Text('・$bullet'),
                const SizedBox(height: 4),
              ],
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }
}
