import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show Hmac, sha256;
import 'package:crypto/crypto.dart' as crypto;
import 'package:encrypt/encrypt.dart' as enc;

/// Portable AES-256 backup envelope for `'Adatan v2`.
///
/// `PRD.md` §3 (Settings → Backup & Restore): a user passphrase is stretched
/// with PBKDF2-HMAC-SHA256 and the JSON payload is encrypted with AES-256-CBC
/// into a self-describing Base64 blob with a `.adatan.enc` extension.
///
/// Wire format (Base64 of a UTF-8 JSON object):
/// ```json
/// {
///   "format": "adatan.enc", "version": 1,
///   "kdf": "PBKDF2-HMAC-SHA256", "iterations": 120000,
///   "cipher": "AES-256-CBC", "digest": "HMAC-SHA256",
///   "salt": "<b64>", "iv": "<b64>", "data": "<b64>", "mac": "<b64>"
/// }
/// ```
/// The MAC covers `salt || iv || data` under a separate 32-byte key derived in
/// the same PBKDF2 pass, so a wrong passphrase fails the integrity check before
/// any padding is stripped.
class EncryptionService {
  const EncryptionService();

  /// Envelope identity; `importEncrypted` refuses anything else.
  static const String format = 'adatan.enc';
  static const int version = 1;

  /// PBKDF2 rounds. High enough to be expensive offline, low enough that a
  /// phone finishes in well under a second.
  static const int iterations = 120000;

  /// Two 256-bit keys (cipher + MAC) come out of one derivation pass.
  static const int _derivedKeyLength = 64;
  static const int _saltLength = 16;
  static const int _ivLength = 16;

  /// Encrypts [plaintext] under [passphrase] and returns the Base64 envelope.
  String encryptToEnvelope(String plaintext, String passphrase) {
    final salt = _randomBytes(_saltLength);
    final iv = _randomBytes(_ivLength);
    final keys = deriveKeys(passphrase, salt, iterations);
    final cipherKey = Uint8List.sublistView(keys, 0, 32);
    final macKey = Uint8List.sublistView(keys, 32, 64);

    final encrypter = enc.Encrypter(
      enc.AES(enc.Key(cipherKey), mode: enc.AESMode.cbc),
    );
    final cipherBytes = Uint8List.fromList(
      encrypter
          .encryptBytes(utf8.encode(plaintext), iv: enc.IV(iv))
          .bytes,
    );

    final envelope = <String, Object?>{
      'format': format,
      'version': version,
      'kdf': 'PBKDF2-HMAC-SHA256',
      'iterations': iterations,
      'cipher': 'AES-256-CBC',
      'digest': 'HMAC-SHA256',
      'salt': base64.encode(salt),
      'iv': base64.encode(iv),
      'data': base64.encode(cipherBytes),
      'mac': base64.encode(_mac(macKey, salt, iv, cipherBytes)),
    };
    return base64.encode(utf8.encode(jsonEncode(envelope)));
  }

  /// Decrypts an envelope produced by [encryptToEnvelope].
  ///
  /// Throws [FormatException] when the payload is not an `'Adatan` encrypted
  /// backup or the passphrase does not authenticate it.
  String decryptEnvelope(String encoded, String passphrase) {
    final Map<String, Object?> envelope;
    try {
      final decoded = jsonDecode(
        utf8.decode(base64.decode(encoded.trim())),
      );
      if (decoded is! Map) throw const FormatException('Envelope bukan objek.');
      envelope = Map<String, Object?>.from(decoded);
    } on FormatException {
      rethrow;
    } on Object {
      throw const FormatException('Berkas terenkripsi tidak dapat dibaca.');
    }

    if (envelope['format'] != format) {
      throw const FormatException('Bukan berkas .adatan.enc.');
    }
    if ((envelope['version'] as num?)?.toInt() != version) {
      throw const FormatException('Versi berkas terenkripsi tidak dikenal.');
    }

    final salt = _decodeField(envelope, 'salt');
    final iv = _decodeField(envelope, 'iv');
    final data = _decodeField(envelope, 'data');
    final mac = _decodeField(envelope, 'mac');
    final rounds = (envelope['iterations'] as num?)?.toInt() ?? iterations;

    final keys = deriveKeys(passphrase, salt, rounds);
    final cipherKey = Uint8List.sublistView(keys, 0, 32);
    final macKey = Uint8List.sublistView(keys, 32, 64);

    final expected = _mac(macKey, salt, iv, data);
    if (!_constantTimeEquals(expected, mac)) {
      throw const FormatException('Sandi salah atau berkas rusak.');
    }

    final encrypter = enc.Encrypter(
      enc.AES(enc.Key(cipherKey), mode: enc.AESMode.cbc),
    );
    try {
      final plainBytes = encrypter.decryptBytes(
        enc.Encrypted(data),
        iv: enc.IV(iv),
      );
      return utf8.decode(plainBytes);
    } on Object {
      throw const FormatException('Isi berkas tidak dapat didekripsi.');
    }
  }

  /// PBKDF2-HMAC-SHA256 ([keyLength] bytes) — pure Dart on top of `crypto`.
  ///
  /// Exposed so the derivation itself is unit-testable against the RFC 6070
  /// vectors.
  static Uint8List deriveKeys(
    String passphrase,
    List<int> salt,
    int rounds, {
    int keyLength = _derivedKeyLength,
  }) {
    final hmac = Hmac(sha256, utf8.encode(passphrase));
    final output = Uint8List(keyLength);
    final blocks = (keyLength / 32).ceil();
    for (var block = 1; block <= blocks; block++) {
      final seed = Uint8List(salt.length + 4)
        ..setRange(0, salt.length, salt);
      seed.buffer.asByteData().setUint32(salt.length, block, Endian.big);

      var u = Uint8List.fromList(hmac.convert(seed).bytes);
      final acc = Uint8List.fromList(u);
      for (var round = 1; round < rounds; round++) {
        u = Uint8List.fromList(hmac.convert(u).bytes);
        for (var i = 0; i < acc.length; i++) {
          acc[i] ^= u[i];
        }
      }
      final offset = (block - 1) * 32;
      final take = min(32, keyLength - offset);
      output.setRange(offset, offset + take, acc);
    }
    return output;
  }

  static Uint8List _mac(
    List<int> macKey,
    List<int> salt,
    List<int> iv,
    List<int> data,
  ) {
    final message = <int>[...salt, ...iv, ...data];
    return Uint8List.fromList(
      Hmac(sha256, macKey).convert(message).bytes,
    );
  }

  static Uint8List _decodeField(Map<String, Object?> envelope, String key) {
    final value = envelope[key];
    if (value is! String) {
      throw FormatException('Berkas terenkripsi kehilangan field "$key".');
    }
    try {
      return base64.decode(value);
    } on Object {
      throw FormatException('Field "$key" bukan Base64 yang sah.');
    }
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  static Uint8List _randomBytes(int length) {
    final random = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(length, (_) => random.nextInt(256)),
    );
  }

  /// SHA-256 of [value], hex encoded — used by the backup UI to show a
  /// fingerprint of the exported payload.
  static String fingerprint(String value) =>
      crypto.sha256.convert(utf8.encode(value)).toString();
}
