import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'icons.dart';
import 'theme.dart';
import 'widgets.dart';

/// The version in pubspec.yaml, which is also the one the app is built with.
Future<String> _readVersion() async {
  final pubspec = await rootBundle.loadString('pubspec.yaml');
  return RegExp(
    r'^version: ([^+\s]+)',
    multiLine: true,
  ).firstMatch(pubspec)![1]!;
}

const _repo = 'github.com/sajitha-tj/magpence';

/// Opens the source code in the browser, or copies its address where there is
/// none.
Future<void> _openRepo(BuildContext context) async {
  const address = 'https://$_repo';
  final messenger = ScaffoldMessenger.of(context);
  var opened = false;
  try {
    opened =
        await const MethodChannel('magpence/browser')
            .invokeMethod<bool>('open', address) ??
        false;
  } on MissingPluginException {
    // Only Android has it so far.
  }
  if (opened) return;
  await Clipboard.setData(const ClipboardData(text: address));
  say(messenger, 'No browser found, so the address was copied');
}

/// Puts Magpence's own licence on the page with those of its libraries.
void registerOwnLicence() => LicenseRegistry.addLicense(() async* {
  for (final file in const ['LICENSE', 'APP-STORE-PERMISSION.md']) {
    yield LicenseEntryWithLineBreaks(const [
      'Magpence',
    ], await rootBundle.loadString(file));
  }
});

/// What Magpence is, its version and its licence.
class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  final _version = _readVersion();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('About')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const Center(child: MagpieLogo(size: 96)),
          const SizedBox(height: 14),
          Text('Magpence', textAlign: TextAlign.center, style: context.heading),
          FutureBuilder(
            future: _version,
            // Keeps its line while the version is read.
            builder: (context, version) => Text(
              version.hasData ? 'Version ${version.data}' : '',
              textAlign: TextAlign.center,
              style: context.muted,
            ),
          ),
          const SizedBox(height: 20),
          Panel(
            children: [
              const Text(
                'Magpence is a small, friendly budget app that helps you see '
                'where your money goes. Note down what you spend and earn, '
                'set a budget for the month, and see how much is safe to '
                'spend each day. It works offline and needs no sign-up. Your '
                'records stay on your phone, in your hands. It goes online '
                'only for exchange rates, and only if you turn that on.',
              ),
              const Text('It is free and open source, licensed under GPL-3.0.'),
              Row(
                spacing: 8,
                children: [
                  MagIcon('heart', size: 18, color: context.colors.expense),
                  const Flexible(child: Text('Made with love.')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Panel(
            gap: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            children: [
              LinkRow(
                leading: const MagIcon('code'),
                title: 'Source code',
                subtitle: _repo,
                onTap: () => _openRepo(context),
              ),
              LinkRow(
                leading: const MagIcon('note'),
                title: 'Licences',
                subtitle: 'Magpence’s own, and those of the libraries in it',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const LicensePage(applicationName: 'Magpence'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
