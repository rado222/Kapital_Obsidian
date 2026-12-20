import 'package:equatable/equatable.dart';
import 'package:kapital/domain/models/client_appointment.dart';

/// Parsed deep links for contacting a client in 1 tap (Phone, WhatsApp, Telegram).
class ClientContactLinks extends Equatable {
  const ClientContactLinks({
    this.normalizedPhone,
    this.telUri,
    this.whatsappUri,
    this.telegramUri,
    this.telegramHandle,
  });

  final String? normalizedPhone;
  final Uri? telUri;
  final Uri? whatsappUri;
  final Uri? telegramUri;
  final String? telegramHandle;

  bool get hasAny =>
      telUri != null || whatsappUri != null || telegramUri != null;

  @override
  List<Object?> get props => [
        normalizedPhone,
        telUri,
        whatsappUri,
        telegramUri,
        telegramHandle,
      ];
}

/// Parses a client's free-form phone / Telegram string into actionable contact URIs
/// and detects likely duplicate client records.
abstract final class ClientContactHelper {
  static final RegExp _handlePattern = RegExp(
    r'(?:https?://)?(?:t\.me|telegram\.me)/([A-Za-z0-9_]{3,32})|@([A-Za-z0-9_]{3,32})',
    caseSensitive: false,
  );
  static final RegExp _nonDigits = RegExp(r'\D');

  static ClientContactLinks parse(String? rawContact) {
    final trimmed = rawContact?.trim() ?? '';
    if (trimmed.isEmpty) return const ClientContactLinks();

    String? handle;
    final handleMatch = _handlePattern.firstMatch(trimmed);
    if (handleMatch != null) {
      handle = handleMatch.group(1) ?? handleMatch.group(2);
    }

    final normalizedPhone = normalizePhoneE164(trimmed);
    final digitsOnly =
        normalizedPhone?.replaceAll(_nonDigits, '') ?? '';

    final telUri = normalizedPhone != null
        ? Uri(scheme: 'tel', path: normalizedPhone)
        : null;
    final whatsappUri =
        digitsOnly.isNotEmpty ? Uri.parse('https://wa.me/$digitsOnly') : null;

    Uri? telegramUri;
    if (handle != null && handle.isNotEmpty) {
      telegramUri = Uri.parse('https://t.me/$handle');
    } else if (normalizedPhone != null) {
      telegramUri = Uri.parse('https://t.me/$normalizedPhone');
    }

    return ClientContactLinks(
      normalizedPhone: normalizedPhone,
      telUri: telUri,
      whatsappUri: whatsappUri,
      telegramUri: telegramUri,
      telegramHandle: handle,
    );
  }

  /// Normalizes phone input into E.164-like `+79991234567` format when valid.
  ///
  /// Converts 11-digit Russian numbers starting with `8` into `+7...` and
  /// 10-digit numbers starting with `9` into `+79...`.
  static String? normalizePhoneE164(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return null;

    // Strip Telegram handles so digits inside a username (e.g. @anna_1999) are not mistaken for a phone.
    final withoutHandles = trimmed.replaceAll(_handlePattern, ' ');
    final digits = withoutHandles.replaceAll(_nonDigits, '');
    if (digits.length < 7 || digits.length > 15) return null;

    if (digits.length == 11 && digits.startsWith('8')) {
      return '+7${digits.substring(1)}';
    }
    if (digits.length == 10 && digits.startsWith('9')) {
      return '+7$digits';
    }
    if (trimmed.startsWith('+') || digits.length >= 11) {
      return '+$digits';
    }
    return digits;
  }

  /// Finds an existing client whose normalized name or phone matches the candidate.
  static Client? findDuplicateClient({
    required List<Client> clients,
    required String name,
    String? phone,
    String? excludeClientId,
  }) {
    final normalizedName = _normalizeName(name);
    final normalizedPhone = normalizePhoneE164(phone);
    final parsedHandle = parse(phone).telegramHandle?.toLowerCase();

    for (final client in clients) {
      if (excludeClientId != null && client.id == excludeClientId) continue;
      if (normalizedName.isNotEmpty &&
          _normalizeName(client.name) == normalizedName) {
        return client;
      }
      if (normalizedPhone != null &&
          normalizePhoneE164(client.phone) == normalizedPhone) {
        return client;
      }
      if (parsedHandle != null) {
        final existingHandle =
            parse(client.phone).telegramHandle?.toLowerCase();
        if (existingHandle != null && existingHandle == parsedHandle) {
          return client;
        }
      }
    }
    return null;
  }

  static String _normalizeName(String raw) =>
      raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}
