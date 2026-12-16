import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumenpass/features/import/domain/import_parsed_item.dart';
import 'package:lumenpass/features/import/domain/import_provider.dart';
import 'package:lumenpass/features/import/infrastructure/import_parser_service.dart';
import 'package:lumenpass/features/import/infrastructure/one_pux_parser.dart';
import 'package:lumenpass_core/lumenpass_core.dart';

String? _findOnePuxFixturePath() {
  var dir = Directory.current;
  for (var i = 0; i < 6; i++) {
    final dataImport = Directory('${dir.path}/testing/Data-Import');
    if (dataImport.existsSync()) {
      for (final entity in dataImport.listSync()) {
        if (entity is File && entity.path.toLowerCase().endsWith('.1pux')) {
          return entity.path;
        }
      }
    }
    final parent = dir.parent;
    if (parent.path == dir.path) break;
    dir = parent;
  }
  return null;
}

Future<String> _writeTempOnePux(
  Directory dir,
  Map<String, dynamic> exportData, {
  String archiveEntryName = 'export.data',
}) async {
  final archive = Archive();
  final jsonBytes = utf8.encode(jsonEncode(exportData));
  archive.addFile(ArchiveFile(archiveEntryName, jsonBytes.length, jsonBytes));
  final zipBytes = ZipEncoder().encode(archive);
  final file = File('${dir.path}/test_export.1pux');
  await file.writeAsBytes(zipBytes);
  return file.path;
}

ImportParsedItem _itemNamed(List<ImportParsedItem> items, String title) {
  return items.firstWhere(
    (i) => i.title == title,
    orElse: () => fail('No imported item titled "$title"'),
  );
}

void main() {
  const totpService = TOTPService();

  group('OnePuxParser - TOTP extraction and normalization', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('onepux_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('wraps bare Base32 secret from section totp value into otpauth URI',
        () async {
      final path = await _writeTempOnePux(tempDir, {
        'accounts': [
          {
            'vaults': [
              {
                'items': [
                  {
                    'categoryUuid': '001',
                    'overview': {
                      'title': 'Epic Games',
                      'url': 'https://www.epicgames.com',
                    },
                    'details': {
                      'loginFields': [
                        {
                          'designation': 'username',
                          'name': 'username',
                          'value': 'user@example.com',
                          'fieldType': 'E',
                        },
                        {
                          'designation': 'password',
                          'name': 'password',
                          'value': 's3cr3t',
                          'fieldType': 'P',
                        },
                      ],
                      'sections': [
                        {
                          'title': '',
                          'fields': [
                            {
                              'id': 'TOTP_abc123',
                              'title': 'one-time password',
                              'value': {
                                'totp': 'JBSWY3DPEHPK3PXPJBSWY3DPEHPK3PXP',
                              },
                            },
                          ],
                        },
                      ],
                    },
                  },
                ],
              },
            ],
          },
        ],
      });

      final items = await const OnePuxParser().parse(path);
      expect(items, hasLength(1));
      final item = items.first;
      expect(
        item.otpAuthUrl,
        'otpauth://totp/Epic%20Games?secret=JBSWY3DPEHPK3PXPJBSWY3DPEHPK3PXP',
      );
      expect(totpService.isValidOtpAuth(item.otpAuthUrl), isTrue);
      expect(
        totpService.generateCode(
          item.otpAuthUrl,
          timestamp: DateTime(2025, 1, 1, 0, 0, 0),
        ),
        hasLength(6),
      );
    });

    test('strips spaces/hyphens from grouped bare secrets in section totp',
        () async {
      final path = await _writeTempOnePux(tempDir, {
        'accounts': [
          {
            'vaults': [
              {
                'items': [
                  {
                    'categoryUuid': '001',
                    'overview': {'title': 'Mozilla Firefox'},
                    'details': {
                      'loginFields': [
                        {
                          'designation': 'username',
                          'name': 'username',
                          'value': 'fox@example.com',
                          'fieldType': 'E',
                        },
                      ],
                      'sections': [
                        {
                          'title': '',
                          'fields': [
                            {
                              'id': 'TOTP_xyz',
                              'title': 'one-time password',
                              'value': {'totp': 'jbsw y3dp-ehpk 3pxp'},
                            },
                          ],
                        },
                      ],
                    },
                  },
                ],
              },
            ],
          },
        ],
      });

      final items = await const OnePuxParser().parse(path);
      final item = items.first;
      expect(
        item.otpAuthUrl,
        'otpauth://totp/Mozilla%20Firefox?secret=JBSWY3DPEHPK3PXP',
      );
      expect(totpService.isValidOtpAuth(item.otpAuthUrl), isTrue);
    });

    test(
        'extracts section value.totp even when field title is renamed or empty',
        () async {
      final path = await _writeTempOnePux(tempDir, {
        'accounts': [
          {
            'vaults': [
              {
                'items': [
                  {
                    'categoryUuid': '001',
                    'overview': {'title': 'Custom Renamed 2FA'},
                    'details': {
                      'sections': [
                        {
                          'title': 'Security',
                          'fields': [
                            {
                              'id': 'TOTP_renamed',
                              'title': 'Authenticator App',
                              'value': {'totp': 'JBSWY3DPEHPK3PXP'},
                            },
                          ],
                        },
                      ],
                    },
                  },
                  {
                    'categoryUuid': '001',
                    'overview': {'title': 'Empty Title TOTP'},
                    'details': {
                      'sections': [
                        {
                          'title': '',
                          'fields': [
                            {
                              'id': 'field_1',
                              'title': '',
                              'value': {'totp': 'JBSWY3DPEHPK3PXP'},
                            },
                          ],
                        },
                      ],
                    },
                  },
                ],
              },
            ],
          },
        ],
      });

      final items = await const OnePuxParser().parse(path);
      expect(_itemNamed(items, 'Custom Renamed 2FA').otpAuthUrl,
          'otpauth://totp/Custom%20Renamed%202FA?secret=JBSWY3DPEHPK3PXP');
      expect(_itemNamed(items, 'Empty Title TOTP').otpAuthUrl,
          'otpauth://totp/Empty%20Title%20TOTP?secret=JBSWY3DPEHPK3PXP');
    });

    test('does not misclassify 2FA backup/recovery codes as TOTP', () async {
      final path = await _writeTempOnePux(tempDir, {
        'accounts': [
          {
            'vaults': [
              {
                'items': [
                  {
                    'categoryUuid': '001',
                    'overview': {'title': 'HostDZire'},
                    'details': {
                      'sections': [
                        {
                          'title': 'Security',
                          'fields': [
                            {
                              'id': 'backup_1',
                              'title': '2FA Backup Code',
                              'value': {'string': '0ef1 b267 d39c bf9d'},
                            },
                            {
                              'id': 'TOTP_1',
                              'title': 'one-time password',
                              'value': {
                                'totp':
                                    'otpauth://totp/HostDZire?secret=JBSWY3DPEHPK3PXP&issuer=HostDZire',
                              },
                            },
                          ],
                        },
                      ],
                    },
                  },
                ],
              },
            ],
          },
        ],
      });

      final items = await const OnePuxParser().parse(path);
      final item = items.first;
      expect(
        item.otpAuthUrl,
        'otpauth://totp/HostDZire?secret=JBSWY3DPEHPK3PXP&issuer=HostDZire',
      );
      expect(
        item.customFields.any(
          (f) => f.name == 'Security: 2FA Backup Code' &&
              f.value == '0ef1 b267 d39c bf9d',
        ),
        isTrue,
      );
    });

    test('empty loginFields TOTP does not shadow section TOTP', () async {
      final path = await _writeTempOnePux(tempDir, {
        'accounts': [
          {
            'vaults': [
              {
                'items': [
                  {
                    'categoryUuid': '001',
                    'overview': {'title': 'Shadow Check'},
                    'details': {
                      'loginFields': [
                        {
                          'designation': 'TOTP',
                          'name': 'totp',
                          'value': '',
                          'fieldType': 'O',
                        },
                      ],
                      'sections': [
                        {
                          'title': '',
                          'fields': [
                            {
                              'id': 'TOTP_real',
                              'title': 'one-time password',
                              'value': {'totp': 'JBSWY3DPEHPK3PXP'},
                            },
                          ],
                        },
                      ],
                    },
                  },
                ],
              },
            ],
          },
        ],
      });

      final items = await const OnePuxParser().parse(path);
      expect(
        items.first.otpAuthUrl,
        'otpauth://totp/Shadow%20Check?secret=JBSWY3DPEHPK3PXP',
      );
    });

    test('cleans spaces inside otpauth URI secret parameter', () async {
      final path = await _writeTempOnePux(tempDir, {
        'accounts': [
          {
            'vaults': [
              {
                'items': [
                  {
                    'categoryUuid': '001',
                    'overview': {'title': 'Spaced URI'},
                    'details': {
                      'sections': [
                        {
                          'title': '',
                          'fields': [
                            {
                              'id': 'TOTP_1',
                              'title': 'one-time password',
                              'value': {
                                'totp':
                                    'otpauth://totp/Spaced%20URI?secret=jbsw%20y3dp%20ehpk%203pxp&issuer=Example',
                              },
                            },
                          ],
                        },
                      ],
                    },
                  },
                ],
              },
            ],
          },
        ],
      });

      final items = await const OnePuxParser().parse(path);
      final otpUrl = items.first.otpAuthUrl!;
      expect(otpUrl, startsWith('otpauth://totp/'));
      expect(Uri.parse(otpUrl).queryParameters['secret'], 'JBSWY3DPEHPK3PXP');
      expect(Uri.parse(otpUrl).queryParameters['issuer'], 'Example');
      expect(totpService.isValidOtpAuth(otpUrl), isTrue);
    });
  });

  group('OnePuxParser - real .1pux fixture', () {
    final fixturePath = _findOnePuxFixturePath();

    test(
      'extracts and normalizes all 22 TOTP items from 1Password .1pux export',
      () async {
        expect(fixturePath, isNotNull);
        final items = await const ImportParserService().parseFile(
          fixturePath!,
          provider: ImportProviderType.onePassword,
        );

        final totpItems = items
            .where((i) => i.otpAuthUrl != null && i.otpAuthUrl!.isNotEmpty)
            .toList();
        expect(totpItems.length, 22);

        for (final item in totpItems) {
          expect(
            item.otpAuthUrl!.toLowerCase().startsWith('otpauth://'),
            isTrue,
            reason: '${item.title} should normalize to otpauth:// URI',
          );
        }

        final epicGames = totpItems.firstWhere(
          (i) => i.title == 'Epic Games',
          orElse: () => fail('Expected Epic Games with TOTP'),
        );
        expect(epicGames.otpAuthUrl, startsWith('otpauth://totp/Epic%20Games'));
        expect(totpService.isValidOtpAuth(epicGames.otpAuthUrl), isTrue);

        final firefox = totpItems.firstWhere(
          (i) => i.title == 'Mozilla Firefox',
          orElse: () => fail('Expected Mozilla Firefox with TOTP'),
        );
        expect(totpService.isValidOtpAuth(firefox.otpAuthUrl), isTrue);

        // The Cursor item in the fixture has a non-Base32 secret with symbols;
        // preserve the raw URI verbatim without mangling it, and ensure
        // TOTPService returns false rather than throwing.
        final cursor = totpItems.firstWhere(
          (i) => i.title == 'Cursor',
          orElse: () => fail('Expected Cursor with TOTP'),
        );
        expect(
          cursor.otpAuthUrl,
          'otpauth://totp/CRX%2BH-b)EAWi%23Q%23KZ%40gkwb94E'
          '?secret=5MTVgjtJv5PM+DGrkf(H@MSYJLrR&?M-]z',
        );
        expect(totpService.isValidOtpAuth(cursor.otpAuthUrl), isFalse);

        final validTotpCount = totpItems
            .where((i) => totpService.isValidOtpAuth(i.otpAuthUrl))
            .length;
        expect(validTotpCount, 21);
      },
      skip: fixturePath == null ? '1PUX fixture not present' : false,
    );
  });
}
