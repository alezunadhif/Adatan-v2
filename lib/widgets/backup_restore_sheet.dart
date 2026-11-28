import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

/// What the user chose in the import sheet.
class BackupImportRequest {
  const BackupImportRequest({required this.payload, required this.passphrase});

  /// Pasted plain JSON backup or `.adatan.enc` envelope.
  final String payload;

  /// Empty for a plain-JSON backup.
  final String passphrase;

  bool get isEncrypted => passphrase.isNotEmpty;
}

/// Prompts for the passphrase that protects an AES-256 export.
///
/// Resolves to the passphrase, or null when dismissed. Confirmation is required
/// because a mistyped passphrase cannot be recovered.
Future<String?> showBackupPassphraseSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => const _PassphraseSheet(),
  );
}

class _PassphraseSheet extends StatefulWidget {
  const _PassphraseSheet();

  @override
  State<_PassphraseSheet> createState() => _PassphraseSheetState();
}

class _PassphraseSheetState extends State<_PassphraseSheet> {
  final TextEditingController _passphrase = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _passphrase.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _passphrase.text;
    if (value.length < 8) {
      setState(() => _error = 'Minimal 8 karakter.');
      return;
    }
    if (value != _confirm.text) {
      setState(() => _error = 'Ulangi sandi dengan tepat sama.');
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.margin,
          AppTheme.spaceMd,
          AppTheme.margin,
          AppTheme.spaceLg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppTheme.spaceMd),
                decoration: BoxDecoration(
                  color: AppTheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Sandi Backup Terenkripsi',
              style: textTheme.headlineSmall!.copyWith(
                color: AppTheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Sandi ini menurunkan kunci AES-256 lewat PBKDF2-HMAC-SHA256. '
              'Tanpa sandi yang sama, berkas tidak bisa dibuka — tidak ada '
              'pemulihan.',
              style: textTheme.bodySmall!.copyWith(
                color: AppTheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spaceLg),
            _passField(
              controller: _passphrase,
              label: 'Sandi',
              autofocus: true,
            ),
            const SizedBox(height: AppTheme.spaceMd),
            _passField(controller: _confirm, label: 'Ulangi sandi'),
            if (_error != null) ...<Widget>[
              const SizedBox(height: AppTheme.spaceSm),
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.error_outline,
                    size: 15,
                    color: AppTheme.error,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _error!,
                      style: textTheme.labelSmall!.copyWith(
                        color: AppTheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppTheme.spaceLg),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.lock_outline, size: 20),
              label: const Text('Enkripsi & Export'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _passField({
    required TextEditingController controller,
    required String label,
    bool autofocus = false,
  }) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      obscureText: _obscure,
      style: AppTheme.textTheme.titleSmall!.copyWith(
        color: AppTheme.onSurface,
      ),
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppTheme.surfaceContainerLow,
        suffixIcon: IconButton(
          tooltip: _obscure ? 'Tampilkan sandi' : 'Sembunyikan sandi',
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(
            _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            size: 18,
          ),
        ),
        border: OutlineInputBorder(
          borderRadius: AppTheme.cardBorderRadius,
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

/// Prompts for a pasted backup, plain JSON or encrypted.
Future<BackupImportRequest?> showBackupImportSheet(BuildContext context) {
  return showModalBottomSheet<BackupImportRequest>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => const _ImportSheet(),
  );
}

class _ImportSheet extends StatefulWidget {
  const _ImportSheet();

  @override
  State<_ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends State<_ImportSheet> {
  final TextEditingController _payload = TextEditingController();
  final TextEditingController _passphrase = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _payload.dispose();
    _passphrase.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty || !mounted) return;
    setState(() => _payload.text = text);
  }

  void _submit() {
    final payload = _payload.text.trim();
    if (payload.isEmpty) {
      setState(() => _error = 'Tempel isi berkas backup lebih dulu.');
      return;
    }
    Navigator.of(context).pop(
      BackupImportRequest(
        payload: payload,
        passphrase: _passphrase.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = AppTheme.textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.margin,
            AppTheme.spaceMd,
            AppTheme.margin,
            AppTheme.spaceLg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: AppTheme.spaceMd),
                  decoration: BoxDecoration(
                    color: AppTheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Import Backup',
                style: textTheme.headlineSmall!.copyWith(
                  color: AppTheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Tempel hasil Export Plain JSON, atau muatan .adatan.enc '
                'beserta sandinya. Seluruh data lokal akan digantikan dalam '
                'satu transaksi.',
                style: textTheme.bodySmall!.copyWith(
                  color: AppTheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppTheme.spaceLg),
              TextField(
                controller: _payload,
                minLines: 5,
                maxLines: 10,
                style: textTheme.bodySmall!.copyWith(
                  color: AppTheme.onSurface,
                  fontSize: 12,
                ),
                decoration: InputDecoration(
                  hintText: '{ "format": "adatan.backup", … }',
                  filled: true,
                  fillColor: AppTheme.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: AppTheme.cardBorderRadius,
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              TextButton.icon(
                onPressed: _paste,
                icon: const Icon(Icons.content_paste, size: 16),
                label: const Text('Tempel dari clipboard'),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.primary,
                  textStyle: textTheme.labelSmall,
                  minimumSize: const Size(0, 36),
                ),
              ),
              const SizedBox(height: AppTheme.spaceMd),
              TextField(
                controller: _passphrase,
                obscureText: true,
                style: textTheme.titleSmall!.copyWith(
                  color: AppTheme.onSurface,
                ),
                decoration: InputDecoration(
                  labelText: 'Sandi (kosongkan untuk JSON biasa)',
                  filled: true,
                  fillColor: AppTheme.surfaceContainerLow,
                  prefixIcon: const Icon(
                    Icons.vpn_key_outlined,
                    size: 18,
                    color: AppTheme.onSurfaceVariant,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: AppTheme.cardBorderRadius,
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              if (_error != null) ...<Widget>[
                const SizedBox(height: AppTheme.spaceSm),
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.error_outline,
                      size: 15,
                      color: AppTheme.error,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _error!,
                        style: textTheme.labelSmall!.copyWith(
                          color: AppTheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppTheme.spaceLg),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.restore, size: 20),
                label: const Text('Pulihkan Data'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
