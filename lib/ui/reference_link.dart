import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/models.dart';

class ReferenceLink extends StatelessWidget {
  const ReferenceLink(this.reference, {super.key});
  final Reference reference;
  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () async {
      final messenger = ScaffoldMessenger.of(context);
      bool opened;
      try {
        opened = await launchUrl(
          reference.url,
          mode: LaunchMode.externalApplication,
        );
      } on Exception {
        opened = false;
      }
      if (!opened && messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Не удалось открыть ${reference.url.host}')),
        );
      }
    },
    icon: const Icon(Icons.open_in_new, size: 15),
    label: Text(reference.label),
  );
}
