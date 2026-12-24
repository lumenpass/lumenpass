import 'package:otp/otp.dart';

/// Parses otpauth URIs and produces the current TOTP code.
class TOTPService {
  const TOTPService();

  String? generateCode(String? otpAuthUrl, {DateTime? timestamp}) {
    final trimmed = otpAuthUrl?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }

    String rawSecret;
    var period = 30;
    var digits = 6;
    var algorithm = Algorithm.SHA1;

    if (trimmed.toLowerCase().startsWith('otpauth://')) {
      final uri = _tryParseOtpAuthUri(trimmed);
      if (uri == null || uri.scheme.toLowerCase() != 'otpauth') {
        return null;
      }

      final params = _lowercaseParams(uri.queryParameters);
      final paramSecret = params['secret'];
      if (paramSecret == null || paramSecret.trim().isEmpty) {
        return null;
      }
      rawSecret = paramSecret;

      final parsedPeriod = int.tryParse(params['period'] ?? '');
      if (parsedPeriod != null && parsedPeriod > 0) {
        period = parsedPeriod;
      }

      final parsedDigits = int.tryParse(params['digits'] ?? '');
      if (parsedDigits != null && parsedDigits > 0) {
        digits = parsedDigits;
      }

      algorithm = _parseAlgorithm(params['algorithm']);
    } else if (!trimmed.contains('://')) {
      // Support bare Base32 secrets (including space- or hyphen-grouped keys
      // from legacy imports or manual entry).
      final normalizedCandidate = _cleanBase32Secret(trimmed);
      if (!RegExp(r'^[A-Z2-7=]{8,}$').hasMatch(normalizedCandidate)) {
        return null;
      }
      rawSecret = normalizedCandidate;
    } else {
      return null;
    }

    final secret = _cleanBase32Secret(rawSecret);
    if (secret.isEmpty) {
      return null;
    }

    // The `otp` package throws a [FormatException] (e.g. "Invalid Base32
    // characters") when the secret is not valid Base32. Callers may invoke
    // this during a widget build, so swallow the error and return null instead
    // of letting an unhandled exception crash the UI.
    try {
      return OTP.generateTOTPCodeString(
        secret,
        (timestamp ?? DateTime.now()).millisecondsSinceEpoch,
        interval: period,
        length: digits,
        algorithm: algorithm,
        isGoogle: true,
      );
    } catch (_) {
      return null;
    }
  }

  /// Returns true when [otpAuthUrl] is a well-formed otpauth URI (or bare
  /// Base32 secret) whose secret can actually produce a TOTP code. Use this to
  /// validate input before moving to a preview/confirm step.
  bool isValidOtpAuth(String? otpAuthUrl) {
    return generateCode(otpAuthUrl) != null;
  }

  int secondsRemaining(String? otpAuthUrl, {DateTime? timestamp}) {
    final uri = _tryParseOtpAuthUri((otpAuthUrl ?? '').trim());
    final params = uri == null
        ? const <String, String>{}
        : _lowercaseParams(uri.queryParameters);
    final parsedPeriod = int.tryParse(params['period'] ?? '');
    final period =
        (parsedPeriod != null && parsedPeriod > 0) ? parsedPeriod : 30;
    final now = (timestamp ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
    final remainder = now % period;
    return remainder == 0 ? period : period - remainder;
  }

  Uri? _tryParseOtpAuthUri(String raw) {
    final parsed = Uri.tryParse(raw);
    if (parsed != null) return parsed;
    if (raw.contains(' ')) {
      return Uri.tryParse(raw.replaceAll(' ', '%20'));
    }
    return null;
  }

  Map<String, String> _lowercaseParams(Map<String, String> params) {
    return <String, String>{
      for (final entry in params.entries) entry.key.toLowerCase(): entry.value,
    };
  }

  String _cleanBase32Secret(String raw) {
    return raw.replaceAll(RegExp(r'[\s-]+'), '').toUpperCase();
  }

  Algorithm _parseAlgorithm(String? raw) {
    switch ((raw ?? '').replaceAll('-', '').trim().toUpperCase()) {
      case 'SHA256':
        return Algorithm.SHA256;
      case 'SHA512':
        return Algorithm.SHA512;
      case 'SHA1':
      default:
        return Algorithm.SHA1;
    }
  }
}

