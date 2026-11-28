import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_application_adatan/core/services/encryption_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hex helper for the PBKDF2 vectors.
String hex(Uint8List bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  const service = EncryptionService();
  const passphrase = 'kata-sandi-yang-panjang';
  const payload = '{"format":"adatan.backup","habits":[{"id":"a"}]}';

  group('PBKDF2-HMAC-SHA256', () {
    // Published vectors for PBKDF2-HMAC-SHA256 (password "password", salt
    // "salt", dkLen 32).
    test('matches the published c=1 vector', () {
      expect(
        hex(
          EncryptionService.deriveKeys(
            'password',
            utf8.encode('salt'),
            1,
            keyLength: 32,
          ),
        ),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
      );
    });

    test('matches the published c=2 vector', () {
      expect(
        hex(
          EncryptionService.deriveKeys(
            'password',
            utf8.encode('salt'),
            2,
            keyLength: 32,
          ),
        ),
        'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
      );
    });
  });

  group('envelope', () {
    test('round-trips the payload under the right passphrase', () {
      final encoded = service.encryptToEnvelope(payload, passphrase);
      expect(service.decryptEnvelope(encoded, passphrase), payload);
    });

    test('the envelope is self-describing and carries no plaintext', () {
      final encoded = service.encryptToEnvelope(payload, passphrase);
      final envelope =
          jsonDecode(utf8.decode(base64.decode(encoded))) as Map<String, Object?>;
      expect(envelope['format'], EncryptionService.format);
      expect(envelope['version'], EncryptionService.version);
      expect(envelope['kdf'], 'PBKDF2-HMAC-SHA256');
      expect(envelope['cipher'], 'AES-256-CBC');
      expect(envelope['iterations'], EncryptionService.iterations);
      expect(base64.decode(envelope['salt']! as String), hasLength(16));
      expect(base64.decode(envelope['iv']! as String), hasLength(16));
      expect(encoded, isNot(contains('habits')));
    });

    test('the same payload encrypts differently every time (random salt/IV)',
        () {
      final a = service.encryptToEnvelope(payload, passphrase);
      final b = service.encryptToEnvelope(payload, passphrase);
      expect(a, isNot(b));
      expect(service.decryptEnvelope(a, passphrase), payload);
      expect(service.decryptEnvelope(b, passphrase), payload);
    });

    test('a wrong passphrase fails the integrity check', () {
      final encoded = service.encryptToEnvelope(payload, passphrase);
      expect(
        () => service.decryptEnvelope(encoded, 'sandi-lain'),
        throwsA(isA<FormatException>()),
      );
    });

    test('a tampered ciphertext is rejected, not silently decrypted', () {
      final encoded = service.encryptToEnvelope(payload, passphrase);
      final envelope =
          jsonDecode(utf8.decode(base64.decode(encoded))) as Map<String, Object?>;
      final data = base64.decode(envelope['data']! as String);
      data[data.length - 1] ^= 0x01;
      envelope['data'] = base64.encode(data);

      expect(
        () => service.decryptEnvelope(
          base64.encode(utf8.encode(jsonEncode(envelope))),
          passphrase,
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('a tampered MAC is rejected', () {
      final encoded = service.encryptToEnvelope(payload, passphrase);
      final envelope =
          jsonDecode(utf8.decode(base64.decode(encoded))) as Map<String, Object?>;
      envelope['mac'] = base64.encode(Uint8List(32));

      expect(
        () => service.decryptEnvelope(
          base64.encode(utf8.encode(jsonEncode(envelope))),
          passphrase,
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('non-envelope input is refused with a readable error', () {
      expect(
        () => service.decryptEnvelope('bukan-base64-json', passphrase),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
