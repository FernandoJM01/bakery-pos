import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../catalog/data/catalog_admin_service.dart';
import '../domain/documents.dart';
import 'logo_reader.dart';
import 'ticket_preview.dart';

/// Logo widths the owner can pick, in dots of the 576 a line has.
enum LogoSize {
  small(256),
  medium(352),
  large(448);

  const LogoSize(this.dots);
  final int dots;
}

/// Reads a picked picture into a logo; tests override it.
final logoReaderProvider =
    Provider<Future<ReceiptLogo?> Function(Uint8List file, int width)>(
      (ref) =>
          (file, width) => readLogo(file, width: width),
    );

/// The ticket's design, logo and QR, with the ticket drawn beside them as
/// it will print (M28). The back office's Ticket page and Light's Negocio
/// tab both use it; [value] carries the business details the preview shows.
class ReceiptDesignEditor extends ConsumerStatefulWidget {
  const ReceiptDesignEditor({
    super.key,
    required this.value,
    required this.onChanged,
    this.branch,
    this.showControls = true,
  });

  final BusinessInfo value;
  final ValueChanged<BusinessInfo> onChanged;
  final String? branch;

  /// False shows only the ticket: a branch that takes the company's
  /// design, logo and QR (M28).
  final bool showControls;

  @override
  ConsumerState<ReceiptDesignEditor> createState() =>
      _ReceiptDesignEditorState();
}

class _ReceiptDesignEditorState extends ConsumerState<ReceiptDesignEditor> {
  late final _qr = TextEditingController(text: widget.value.qrUrl);
  Uint8List? _file;
  LogoSize _size = LogoSize.medium;
  bool _reading = false;
  String? _error;

  @override
  void dispose() {
    _qr.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final picked = await ref.read(photoPickerProvider)();
    if (picked == null) return;
    _file = picked.bytes;
    await _read();
  }

  Future<void> _read() async {
    final file = _file;
    if (file == null) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _reading = true;
      _error = null;
    });
    final logo = await ref.read(logoReaderProvider)(file, _size.dots);
    if (!mounted) return;
    setState(() {
      _reading = false;
      _error = logo == null ? l10n.tkLogoError : null;
    });
    if (logo != null) widget.onChanged(widget.value.copyWith(logo: () => logo));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final v = widget.value;
    final designs = [
      (ReceiptDesign.classic, l10n.tkDesignClassic, l10n.tkDesignClassicHint),
      (
        ReceiptDesign.classicSaver,
        l10n.tkDesignClassicSaver,
        l10n.tkDesignClassicSaverHint,
      ),
      (ReceiptDesign.modern, l10n.tkDesignModern, l10n.tkDesignModernHint),
      (ReceiptDesign.artisan, l10n.tkDesignArtisan, l10n.tkDesignArtisanHint),
    ];
    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Label(l10n.tkDesign),
        for (final (d, title, hint) in designs)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _DesignCard(
              key: Key('tk-design-${d.wire}'),
              title: title,
              hint: hint,
              selected: v.design == d,
              onTap: () => widget.onChanged(v.copyWith(design: d)),
            ),
          ),
        const SizedBox(height: 12),
        _Label(l10n.tkLogo),
        Text(
          l10n.tkLogoHint,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              key: const Key('tk-logo-upload'),
              onPressed: _reading ? null : _pick,
              icon: _reading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_outlined),
              label: Text(l10n.tkLogoUpload),
            ),
            if (v.logo != null)
              TextButton(
                key: const Key('tk-logo-remove'),
                onPressed: () {
                  _file = null;
                  widget.onChanged(v.copyWith(logo: () => null));
                },
                child: Text(l10n.tkLogoRemove),
              ),
          ],
        ),
        if (_file != null) ...[
          const SizedBox(height: 10),
          Text(l10n.tkLogoSize, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 4),
          SegmentedButton<LogoSize>(
            key: const Key('tk-logo-size'),
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: LogoSize.small,
                label: Text(l10n.tkLogoSmall),
              ),
              ButtonSegment(
                value: LogoSize.medium,
                label: Text(l10n.tkLogoMedium),
              ),
              ButtonSegment(
                value: LogoSize.large,
                label: Text(l10n.tkLogoLarge),
              ),
            ],
            selected: {_size},
            onSelectionChanged: (s) {
              setState(() => _size = s.first);
              _read();
            },
          ),
        ],
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error!,
              key: const Key('tk-logo-error'),
              style: const TextStyle(color: AppColors.alertRed),
            ),
          ),
        const SizedBox(height: 16),
        _Label(l10n.tkQr),
        TextField(
          key: const Key('tk-qr'),
          controller: _qr,
          maxLength: 300,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            helperText: l10n.tkQrHint,
            helperMaxLines: 3,
          ),
          onChanged: (s) => widget.onChanged(v.copyWith(qrUrl: s.trim())),
        ),
      ],
    );
    final preview = Column(
      children: [
        _Label(l10n.tkPreview),
        const SizedBox(height: 4),
        TicketPreview(
          lines: receiptDocument(
            l10n,
            sampleReceipt(),
            widget.branch,
            business: v,
          ),
          width: 300,
        ),
      ],
    );
    if (!widget.showControls) return Center(child: preview);
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth >= 720
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: controls),
                const SizedBox(width: 24),
                preview,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [controls, const SizedBox(height: 20), preview],
            ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
    ),
  );
}

class _DesignCard extends StatelessWidget {
  const _DesignCard({
    super.key,
    required this.title,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppColors.amberGlow : AppColors.surfaceCard,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(
        color: selected ? AppColors.primaryAmber : AppColors.surfaceHighlight,
        width: selected ? 2 : 1,
      ),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? AppColors.primaryAmber : AppColors.textMuted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    hint,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
