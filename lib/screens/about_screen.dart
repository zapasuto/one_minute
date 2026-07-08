import 'package:flutter/material.dart';
import 'package:one_minute/content/privacy_policy.dart';
import 'package:one_minute/screens/privacy_policy_screen.dart';
import 'package:url_launcher/url_launcher.dart' as url_launcher;

typedef PrivacyPolicyLauncher = Future<bool> Function(Uri uri);

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key, this.launchPrivacyPolicy});

  final PrivacyPolicyLauncher? launchPrivacyPolicy;

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  bool _isOpeningPublicPolicy = false;

  Future<void> _openPublicPrivacyPolicy() async {
    if (_isOpeningPublicPolicy) {
      return;
    }

    setState(() {
      _isOpeningPublicPolicy = true;
    });

    var opened = false;
    try {
      final launcher = widget.launchPrivacyPolicy ?? _launchInExternalBrowser;
      opened = await launcher(PrivacyPolicyContent.publicUri);
    } catch (_) {
      opened = false;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _isOpeningPublicPolicy = false;
    });

    if (!opened) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('プライバシーポリシーを開けませんでした。')));
    }
  }

  static Future<bool> _launchInExternalBrowser(Uri uri) {
    return url_launcher.launchUrl(
      uri,
      mode: url_launcher.LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('このアプリについて')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  PrivacyPolicyContent.appName,
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => const PrivacyPolicyScreen(),
                      ),
                    );
                  },
                  child: const Text(PrivacyPolicyContent.title),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _isOpeningPublicPolicy
                      ? null
                      : _openPublicPrivacyPolicy,
                  child: const Text('Webで開く'),
                ),
                const SizedBox(height: 24),
                Text(
                  'お問い合わせ',
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const SelectableText(
                  PrivacyPolicyContent.contactEmail,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
