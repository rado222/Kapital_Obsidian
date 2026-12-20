import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:kapital/domain/models/cloud_sync_state.dart';

/// Authenticated Supabase Auth token bundle returned on sign-in or refresh.
class SupabaseAuthTokens {
  const SupabaseAuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
    required this.email,
  });

  final String accessToken;
  final String refreshToken;
  final String userId;
  final String email;
}

/// Lightweight REST client talking directly to Supabase Auth + PostgREST.
///
/// Requires zero heavy native SDKs and accepts an injectable [http.Client] for
/// deterministic unit testing.
class SupabaseVaultClient {
  SupabaseVaultClient({http.Client? httpClient})
      : _client = httpClient ?? http.Client();

  final http.Client _client;

  static const Duration _timeout = Duration(seconds: 20);

  String normalizeProjectUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        uri.scheme.toLowerCase() != 'https' ||
        uri.host.trim().isEmpty) {
      throw const CloudSyncException(
        'Enter a valid HTTPS Supabase project URL (e.g. https://xyz.supabase.co).',
      );
    }
    final normalized = trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
    return normalized;
  }

  Future<SupabaseAuthTokens> signInWithPassword({
    required String supabaseUrl,
    required String anonKey,
    required String email,
    required String password,
  }) async {
    final base = normalizeProjectUrl(supabaseUrl);
    final uri = Uri.parse('$base/auth/v1/token?grant_type=password');
    final response = await _client
        .post(
          uri,
          headers: {
            'apikey': anonKey.trim(),
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'email': email.trim(),
            'password': password,
          }),
        )
        .timeout(_timeout);

    return _parseAuthResponse(response);
  }

  Future<SupabaseAuthTokens> signUpWithPassword({
    required String supabaseUrl,
    required String anonKey,
    required String email,
    required String password,
  }) async {
    final base = normalizeProjectUrl(supabaseUrl);
    final uri = Uri.parse('$base/auth/v1/signup');
    final response = await _client
        .post(
          uri,
          headers: {
            'apikey': anonKey.trim(),
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'email': email.trim(),
            'password': password,
          }),
        )
        .timeout(_timeout);

    return _parseAuthResponse(response, isSignUp: true);
  }

  Future<SupabaseAuthTokens> refreshAccessToken({
    required String supabaseUrl,
    required String anonKey,
    required String refreshToken,
  }) async {
    final base = normalizeProjectUrl(supabaseUrl);
    final uri = Uri.parse('$base/auth/v1/token?grant_type=refresh_token');
    final response = await _client
        .post(
          uri,
          headers: {
            'apikey': anonKey.trim(),
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'refresh_token': refreshToken}),
        )
        .timeout(_timeout);

    return _parseAuthResponse(response);
  }

  Future<CloudSyncSnapshot?> fetchVault({
    required String supabaseUrl,
    required String anonKey,
    required String accessToken,
    required String userId,
  }) async {
    final base = normalizeProjectUrl(supabaseUrl);
    final uri = Uri.parse(
      '$base/rest/v1/kapital_vaults'
      '?user_id=eq.${Uri.encodeQueryComponent(userId)}'
      '&select=user_id,revision,device_name,updated_at,payload_json',
    );
    final response = await _client
        .get(
          uri,
          headers: {
            'apikey': anonKey.trim(),
            'Authorization': 'Bearer $accessToken',
            'Accept': 'application/json',
          },
        )
        .timeout(_timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _buildHttpError(response);
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List<dynamic> || decoded.isEmpty) {
      return null;
    }
    final first = decoded.first;
    if (first is! Map<Object?, Object?>) return null;
    final row = Map<String, dynamic>.from(first);
    final payloadField = row['payload_json'];
    final payloadJson = payloadField is String
        ? payloadField
        : jsonEncode(payloadField);

    return CloudSyncSnapshot(
      userId: (row['user_id'] as String?) ?? userId,
      revision: (row['revision'] as num?)?.toInt() ?? 1,
      deviceName: (row['device_name'] as String?) ?? '',
      updatedAt: DateTime.tryParse((row['updated_at'] as String?) ?? '') ??
          DateTime.now().toUtc(),
      payloadJson: payloadJson,
    );
  }

  Future<void> upsertVault({
    required String supabaseUrl,
    required String anonKey,
    required String accessToken,
    required CloudSyncSnapshot snapshot,
  }) async {
    final base = normalizeProjectUrl(supabaseUrl);
    final uri = Uri.parse(
      '$base/rest/v1/kapital_vaults?on_conflict=user_id',
    );
    final decodedPayload = jsonDecode(snapshot.payloadJson);
    final response = await _client
        .post(
          uri,
          headers: {
            'apikey': anonKey.trim(),
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
            'Prefer': 'resolution=merge-duplicates,return=minimal',
          },
          body: jsonEncode({
            'user_id': snapshot.userId,
            'revision': snapshot.revision,
            'device_name': snapshot.deviceName,
            'updated_at': snapshot.updatedAt.toUtc().toIso8601String(),
            'payload_json': decodedPayload,
          }),
        )
        .timeout(_timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _buildHttpError(response);
    }
  }

  SupabaseAuthTokens _parseAuthResponse(
    http.Response response, {
    bool isSignUp = false,
  }) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _buildHttpError(response);
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<Object?, Object?>) {
      throw const CloudSyncException('Unexpected response from Supabase Auth.');
    }
    final map = Map<String, dynamic>.from(decoded);
    final accessToken = map['access_token'] as String?;
    final refreshToken = map['refresh_token'] as String?;
    final userRaw = map['user'];
    final user = userRaw is Map<Object?, Object?>
        ? Map<String, dynamic>.from(userRaw)
        : const <String, dynamic>{};
    final userId = user['id'] as String?;
    final email = user['email'] as String? ?? '';

    if (accessToken == null ||
        accessToken.isEmpty ||
        refreshToken == null ||
        refreshToken.isEmpty ||
        userId == null ||
        userId.isEmpty) {
      if (isSignUp) {
        throw const CloudSyncException(
          'Account created. Confirm your email in Supabase (or disable email confirmation) and sign in.',
        );
      }
      throw const CloudSyncException('Supabase Auth did not return a session.');
    }

    return SupabaseAuthTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      userId: userId,
      email: email,
    );
  }

  CloudSyncException _buildHttpError(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<Object?, Object?>) {
        final msg = (decoded['error_description'] ??
                decoded['msg'] ??
                decoded['message'] ??
                decoded['error'])
            ?.toString();
        if (msg != null && msg.isNotEmpty) {
          return CloudSyncException(msg, statusCode: response.statusCode);
        }
      }
    } catch (_) {}
    return CloudSyncException(
      'Supabase request failed (HTTP ${response.statusCode}).',
      statusCode: response.statusCode,
    );
  }
}
