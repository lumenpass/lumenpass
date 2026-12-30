import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';

import '../domain/import_parsed_item.dart';

class OnePuxParser {
  const OnePuxParser();

  Future<List<ImportParsedItem>> parse(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw FormatException('File not found: $filePath');
    }

    final bytes = await file.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);

    ArchiveFile? dataFile;
    for (final archiveFile in archive) {
      if (archiveFile.isFile &&
          (archiveFile.name == 'export.data' ||
              archiveFile.name.endsWith('/export.data'))) {
        dataFile = archiveFile;
        break;
      }
    }

    if (dataFile == null) {
      throw const FormatException(
          'Invalid 1PUX file: missing export.data inside archive');
    }

    final jsonContent = utf8.decode(dataFile.content as List<int>);
    final jsonData = jsonDecode(jsonContent) as Map<String, dynamic>;
    return _parseJson(jsonData);
  }

  List<ImportParsedItem> _parseJson(Map<String, dynamic> jsonData) {
    final accounts = jsonData['accounts'] as List<dynamic>?;
    if (accounts == null || accounts.isEmpty) {
      throw const FormatException(
          'Invalid 1PUX file: no accounts found in export data');
    }

    final items = <ImportParsedItem>[];

    for (final account in accounts) {
      final accountMap = account as Map<String, dynamic>;
      final vaults = accountMap['vaults'] as List<dynamic>?;
      if (vaults == null) continue;

      for (final vault in vaults) {
        final vaultMap = vault as Map<String, dynamic>;
        final vaultItems = vaultMap['items'] as List<dynamic>?;
        if (vaultItems == null) continue;

        for (final item in vaultItems) {
          final itemMap = item as Map<String, dynamic>;
          final parsed = _parseItem(itemMap);
          if (parsed != null) {
            items.add(parsed);
          }
        }
      }
    }

    if (items.isEmpty) {
      throw const FormatException(
          'No login items found in 1PUX export file');
    }

    return items;
  }

  ImportParsedItem? _parseItem(Map<String, dynamic> itemMap) {
    final categoryUuid = itemMap['categoryUuid'] as String? ?? '';

    if (!categoryUuid.contains('001')) {
      return null;
    }

    final overview = itemMap['overview'] as Map<String, dynamic>? ?? {};
    final details = itemMap['details'] as Map<String, dynamic>? ?? {};

    final title = (overview['title'] as String?) ?? '';
    final url = _extractUrl(overview);
    final tags = _extractTags(overview);
    final subtitle = (overview['subtitle'] as String?) ?? '';
    final notesRaw = details['notesPlain'] as String?;

    String? username;
    String? password;
    String? otpAuthUrl;
    final customFields = <CustomImportField>[];

    final loginFields = details['loginFields'] as List<dynamic>?;
    if (loginFields != null) {
      for (final lf in loginFields) {
        if (lf is! Map<String, dynamic>) continue;
        final designation = (lf['designation'] as String? ?? '').trim();
        final name = (lf['name'] as String? ?? '').trim();
        final value = lf['value'] as String? ?? '';
        final fieldType = (lf['fieldType'] as String? ?? '').trim();

        final dLower = designation.toLowerCase();
        final nLower = name.toLowerCase();
        final ftUpper = fieldType.toUpperCase();

        if (dLower == 'username' || nLower == 'username') {
          if (value.isNotEmpty) {
            username = value;
          }
        } else if (dLower == 'password' || nLower == 'password') {
          if (value.isNotEmpty) {
            password = value;
          }
        } else if (_isLoginTotpField(
          designation: dLower,
          name: nLower,
          fieldType: ftUpper,
          value: value,
        )) {
          final normalized = _normalizeTotp(
            value,
            _totpLabel(title, subtitle),
          );
          if (normalized != null) {
            otpAuthUrl ??= normalized;
          }
        } else if (name.isNotEmpty && value.isNotEmpty && ftUpper != 'T') {
          customFields.add(CustomImportField(
            name: name,
            value: value,
            isProtected: ftUpper == 'P',
          ));
        }
      }
    }

    if (username == null || username.isEmpty) {
      final subtitleLower = subtitle.toLowerCase();
      if (subtitle.isNotEmpty &&
          !subtitleLower.contains('signs in with') &&
          !subtitleLower.contains('sign in with') &&
          !subtitleLower.contains('google') &&
          !subtitleLower.contains('facebook')) {
        username = subtitle;
      }
    }

    final sections = details['sections'] as List<dynamic>?;
    if (sections != null) {
      for (final section in sections) {
        if (section is! Map<String, dynamic>) continue;
        final sectionTitle = (section['title'] as String? ?? '').trim();
        final fields = section['fields'] as List<dynamic>?;
        if (fields == null) continue;

        for (final field in fields) {
          if (field is! Map<String, dynamic>) continue;
          final fieldId = (field['id'] as String? ?? '').trim();
          final fieldTitle = (field['title'] as String? ?? '').trim();
          final valueMap = field['value'] as Map<String, dynamic>? ?? {};

          if (valueMap.isEmpty) continue;

          for (final entry in valueMap.entries) {
            final v = entry.value;
            if (v == null || v is Map || v is List) continue;
            final rawValue = v.toString();
            if (rawValue.trim().isEmpty) continue;

            final keyLower = entry.key.trim().toLowerCase();
            final fTitle = fieldTitle.toLowerCase();

            if (fTitle == 'username' &&
                (username == null || username.isEmpty)) {
              username = rawValue;
            } else if (fTitle == 'password' &&
                (password == null || password.isEmpty)) {
              password = rawValue;
            } else if (fTitle == 'notes' && notesRaw == null) {
              // Already handled notesPlain above
            } else if (_isSectionTotpField(
              valueKey: keyLower,
              fieldId: fieldId,
              fieldTitle: fTitle,
              value: rawValue,
            )) {
              final normalized = _normalizeTotp(
                rawValue,
                _totpLabel(title, subtitle),
              );
              if (normalized != null && otpAuthUrl == null) {
                otpAuthUrl = normalized;
              } else if (normalized != null && fieldTitle.isNotEmpty) {
                customFields.add(CustomImportField(
                  name:
                      '${sectionTitle.isNotEmpty ? "$sectionTitle: " : ""}$fieldTitle',
                  value: normalized,
                  isProtected: true,
                ));
              }
            } else if (fieldTitle.isNotEmpty) {
              customFields.add(CustomImportField(
                name:
                    '${sectionTitle.isNotEmpty ? "$sectionTitle: " : ""}$fieldTitle',
                value: rawValue,
                isProtected: keyLower == 'concealed',
              ));
            }
          }
        }
      }
    }

    final item = ImportParsedItem(
      title: title,
      username: username,
      password: password,
      url: url,
      otpAuthUrl: otpAuthUrl,
      notes: notesRaw,
      tags: tags,
      customFields: customFields,
    );

    item.storeSourceField('subtitle', subtitle);

    if (title.isEmpty) {
      final fallbackTitle = subtitle.isNotEmpty ? subtitle : 'Untitled';
      item.addError('Missing title. Using fallback: "$fallbackTitle"');
    }

    return item;
  }

  String? _extractUrl(Map<String, dynamic> overview) {
    final url = overview['url'] as String?;
    if (url != null && url.isNotEmpty) {
      final comma = url.indexOf(',');
      if (comma > 0) {
        return url.substring(0, comma);
      }
      return url;
    }

    final urls = overview['urls'] as List<dynamic>?;
    if (urls != null && urls.isNotEmpty) {
      final first = urls.first as Map<String, dynamic>?;
      return first?['url'] as String?;
    }

    return null;
  }

  List<String> _extractTags(Map<String, dynamic> overview) {
    final tags = overview['tags'] as List<dynamic>?;
    if (tags == null || tags.isEmpty) return const <String>[];
    return tags
        .map((t) => t.toString().trim())
        .where((t) => t.isNotEmpty)
        .toList(growable: false);
  }

  bool _isRecoveryFieldTitle(String titleLower) {
    return titleLower.contains('recovery') || titleLower.contains('backup');
  }

  bool _isLoginTotpField({
    required String designation,
    required String name,
    required String fieldType,
    required String value,
  }) {
    if (designation == 'totp' || designation == 'otp' || fieldType == 'O') {
      return true;
    }
    if (value.trim().toLowerCase().startsWith('otpauth://')) {
      return true;
    }
    if (_isRecoveryFieldTitle(name)) {
      return false;
    }
    return name == 'totp' ||
        name == 'otp' ||
        name.contains('one-time') ||
        name.contains('one time');
  }

  bool _isSectionTotpField({
    required String valueKey,
    required String fieldId,
    required String fieldTitle,
    required String value,
  }) {
    if (valueKey == 'totp') {
      return true;
    }
    if (value.trim().toLowerCase().startsWith('otpauth://')) {
      return true;
    }
    if (_isRecoveryFieldTitle(fieldTitle)) {
      return false;
    }
    if (fieldId.toUpperCase().startsWith('TOTP_')) {
      return true;
    }
    return fieldTitle.contains('one-time') ||
        fieldTitle.contains('one time') ||
        fieldTitle == 'totp' ||
        fieldTitle == 'otp';
  }

  String _totpLabel(String title, String subtitle) {
    if (title.trim().isNotEmpty) return title.trim();
    if (subtitle.trim().isNotEmpty) return subtitle.trim();
    return '1Password';
  }

  /// Normalizes a 1Password TOTP value into a canonical `otpauth://` URI.
  ///
  /// 1PUX stores TOTP fields either as `otpauth://...` URIs or as bare Base32
  /// secrets (sometimes grouped with spaces or hyphens). Bare secrets are
  /// cleaned and wrapped in `otpauth://totp/<account>?secret=<SECRET>` so that
  /// [TOTPService] and external authenticators handle them uniformly.
  String? _normalizeTotp(String? raw, String accountLabel) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.toLowerCase().startsWith('otpauth://')) {
      final uri = Uri.tryParse(trimmed) ??
          (trimmed.contains(' ')
              ? Uri.tryParse(trimmed.replaceAll(' ', '%20'))
              : null);
      if (uri == null) return trimmed;

      final updatedParams = <String, String>{};
      String? rawSecret;
      String? secretKey;
      for (final entry in uri.queryParameters.entries) {
        if (entry.key.toLowerCase() == 'secret') {
          rawSecret ??= entry.value;
          secretKey ??= entry.key;
          updatedParams['secret'] = entry.value;
        } else {
          updatedParams[entry.key] = entry.value;
        }
      }

      if (rawSecret == null || rawSecret.trim().isEmpty) {
        return trimmed;
      }

      final cleanedSecret =
          rawSecret.replaceAll(RegExp(r'[\s-]+'), '').toUpperCase();
      if (!RegExp(r'^[A-Z2-7=]+$').hasMatch(cleanedSecret)) {
        return trimmed;
      }
      if (cleanedSecret == rawSecret &&
          secretKey == 'secret' &&
          !trimmed.contains(' ')) {
        return trimmed;
      }

      updatedParams['secret'] = cleanedSecret;
      return uri.replace(queryParameters: updatedParams).toString();
    }

    final secret = trimmed.replaceAll(RegExp(r'[\s-]+'), '').toUpperCase();
    if (secret.isEmpty) return null;

    final account = Uri.encodeComponent(
      accountLabel.trim().isEmpty ? '1Password' : accountLabel.trim(),
    );
    return 'otpauth://totp/$account?secret=$secret';
  }
}
