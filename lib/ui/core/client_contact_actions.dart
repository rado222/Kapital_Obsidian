import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kapital/domain/use_cases/client_contact_links.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens a client contact deep link externally with safe error handling.
Future<void> launchClientContactUri(BuildContext context, Uri uri) async {
  unawaited(HapticFeedback.selectionClick());
  try {
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              'Не удалось открыть приложение для связи',
              'Could not open the messaging or phone app',
            ),
          ),
        ),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              'Не удалось открыть приложение для связи',
              'Could not open the messaging or phone app',
            ),
          ),
        ),
      );
    }
  }
}

/// 1-tap Telegram / WhatsApp / Call action bar shown in a client's detail sheet.
class ClientContactActionBar extends StatelessWidget {
  const ClientContactActionBar({
    super.key,
    required this.contactText,
  });

  final String? contactText;

  @override
  Widget build(BuildContext context) {
    final links = ClientContactHelper.parse(contactText);
    if (!links.hasAny) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (links.telegramUri != null)
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            onPressed: () =>
                launchClientContactUri(context, links.telegramUri!),
            icon: const Icon(Icons.send_rounded, size: 15),
            label: const Text('Telegram'),
          ),
        if (links.whatsappUri != null)
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            onPressed: () =>
                launchClientContactUri(context, links.whatsappUri!),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15),
            label: const Text('WhatsApp'),
          ),
        if (links.telUri != null)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            onPressed: () => launchClientContactUri(context, links.telUri!),
            icon: const Icon(Icons.call_outlined, size: 15),
            label: Text(context.tr('Позвонить', 'Call')),
          ),
      ],
    );
  }
}

/// Compact 1-tap contact menu icon for appointment cards when client has phone/Telegram.
class ClientQuickContactButton extends StatelessWidget {
  const ClientQuickContactButton({
    super.key,
    required this.contactText,
  });

  final String? contactText;

  @override
  Widget build(BuildContext context) {
    final links = ClientContactHelper.parse(contactText);
    if (!links.hasAny) return const SizedBox.shrink();

    return PopupMenuButton<Uri>(
      tooltip: context.tr('Связаться с клиентом', 'Contact client'),
      padding: EdgeInsets.zero,
      icon: const Icon(Icons.chat_outlined, size: 18),
      onSelected: (uri) => launchClientContactUri(context, uri),
      itemBuilder: (menuCtx) => [
        if (links.telegramUri != null)
          PopupMenuItem<Uri>(
            value: links.telegramUri,
            child: const Row(
              children: [
                Icon(Icons.send_rounded, size: 17),
                SizedBox(width: 8),
                Text('Telegram'),
              ],
            ),
          ),
        if (links.whatsappUri != null)
          PopupMenuItem<Uri>(
            value: links.whatsappUri,
            child: const Row(
              children: [
                Icon(Icons.chat_bubble_outline_rounded, size: 17),
                SizedBox(width: 8),
                Text('WhatsApp'),
              ],
            ),
          ),
        if (links.telUri != null)
          PopupMenuItem<Uri>(
            value: links.telUri,
            child: Row(
              children: [
                const Icon(Icons.call_outlined, size: 17),
                const SizedBox(width: 8),
                Text(menuCtx.tr('Позвонить', 'Call')),
              ],
            ),
          ),
      ],
    );
  }
}
