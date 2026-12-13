import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_shadows.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';

/// Shared Pastel Couture dark-ink glass viewer for in-memory decrypted documents,
/// portfolio photographs, and official PDF receipts without writing to disk.
class MkPastelMediaPreview extends StatefulWidget {
  const MkPastelMediaPreview({
    super.key,
    required this.title,
    required this.bytes,
    this.eyebrow = 'ENCRYPTED IN-MEMORY PREVIEW',
    this.subtitle,
    this.primaryLabel = 'Front Side',
    this.secondaryLabel = 'Back Side',
    this.secondaryBytes,
    this.onLoadSecondary,
  });

  final String title;
  final Uint8List bytes;
  final String eyebrow;
  final String? subtitle;
  final String primaryLabel;
  final String secondaryLabel;
  final Uint8List? secondaryBytes;
  final Future<Uint8List?> Function()? onLoadSecondary;

  static Future<void> show(
    BuildContext context, {
    required String title,
    required Uint8List bytes,
    String eyebrow = 'ENCRYPTED IN-MEMORY PREVIEW',
    String? subtitle,
    String primaryLabel = 'Front Side',
    String secondaryLabel = 'Back Side',
    Uint8List? secondaryBytes,
    Future<Uint8List?> Function()? onLoadSecondary,
  }) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: title,
      barrierColor: MkColors.primaryInk.withValues(alpha: 0.56),
      transitionDuration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 280),
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, __, ___) {
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween(begin: 0.94, end: 1.0).animate(
              CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
            ),
            child: MkPastelMediaPreview(
              title: title,
              bytes: bytes,
              eyebrow: eyebrow,
              subtitle: subtitle,
              primaryLabel: primaryLabel,
              secondaryLabel: secondaryLabel,
              secondaryBytes: secondaryBytes,
              onLoadSecondary: onLoadSecondary,
            ),
          ),
        );
      },
    );
  }

  static bool isPdfBytes(Uint8List bytes) {
    return bytes.length >= 4 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46;
  }

  @override
  State<MkPastelMediaPreview> createState() => _MkPastelMediaPreviewState();
}

class _MkPastelMediaPreviewState extends State<MkPastelMediaPreview> {
  int _activeIndex = 0;
  Uint8List? _loadedSecondary;
  bool _loadingSecondary = false;
  String? _secondaryError;

  @override
  void initState() {
    super.initState();
    _loadedSecondary = widget.secondaryBytes;
  }

  bool get _hasSecondaryOption =>
      _loadedSecondary != null || widget.onLoadSecondary != null;

  Uint8List? get _currentBytes => _activeIndex == 0
      ? widget.bytes
      : _loadedSecondary;

  Future<void> _selectIndex(int index) async {
    if (_activeIndex == index) return;
    setState(() {
      _activeIndex = index;
      _secondaryError = null;
    });
    if (index == 1 &&
        _loadedSecondary == null &&
        widget.onLoadSecondary != null &&
        !_loadingSecondary) {
      setState(() => _loadingSecondary = true);
      try {
        final fetched = await widget.onLoadSecondary!();
        if (!mounted) return;
        setState(() {
          _loadedSecondary = fetched;
          _loadingSecondary = false;
          if (fetched == null || fetched.isEmpty) {
            _secondaryError = 'No ${widget.secondaryLabel.toLowerCase()} stored.';
          }
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _loadingSecondary = false;
          _secondaryError =
              'Could not decrypt ${widget.secondaryLabel.toLowerCase()} preview.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeBytes = _currentBytes;
    final isPdf = activeBytes != null && MkPastelMediaPreview.isPdfBytes(activeBytes);
    final maxStageHeight = (MediaQuery.sizeOf(context).height * 0.56)
        .clamp(220.0, 480.0);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: MkColors.primaryInk.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: MkColors.glassBorderDark),
              boxShadow: MkShadows.elevated,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.eyebrow.toUpperCase(),
                            style: MkTypography.eyebrow.copyWith(
                              color: MkColors.champagne,
                              fontSize: 9.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: MkTypography.serifDisplayFont(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              color: MkColors.pureWhite,
                            ),
                          ),
                          if (widget.subtitle != null &&
                              widget.subtitle!.trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              widget.subtitle!,
                              style: MkTypography.caption.copyWith(
                                color: MkColors.pearlLavender,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Tooltip(
                      message: 'Close',
                      child: InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: MkColors.pureWhite.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: MkColors.pearlLavender.withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: MkColors.pureWhite,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_hasSecondaryOption) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: MkColors.pureWhite.withValues(alpha: 0.08),
                      borderRadius: MkRadii.pillAll,
                      border: Border.all(
                        color: MkColors.pearlLavender.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        _segmentPill(widget.primaryLabel, 0),
                        _segmentPill(widget.secondaryLabel, 1),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: maxStageHeight,
                    minHeight: 168,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: double.infinity,
                      color: MkColors.midnightIndigo.withValues(alpha: 0.65),
                      child: _loadingSecondary
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: MkColors.champagne,
                              ),
                            )
                          : (_secondaryError != null ||
                                  activeBytes == null ||
                                  activeBytes.isEmpty)
                              ? _EmptyOrErrorStage(
                                  message: _secondaryError ??
                                      'Preview bytes are not available.',
                                )
                              : isPdf
                                  ? _PdfStage(byteLength: activeBytes.length)
                                  : InteractiveViewer(
                                      minScale: 0.85,
                                      maxScale: 4.0,
                                      child: Center(
                                        child: Image.memory(
                                          activeBytes,
                                          fit: BoxFit.contain,
                                          gaplessPlayback: true,
                                          errorBuilder: (_, __, ___) =>
                                              const _EmptyOrErrorStage(
                                            message:
                                                'This image could not be decoded in memory.',
                                          ),
                                        ),
                                      ),
                                    ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 14,
                      color: MkColors.champagne,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        isPdf
                            ? 'Zero-cache encrypted PDF stream'
                            : 'Zero-cache memory preview · Pinch to zoom',
                        style: MkTypography.caption.copyWith(
                          color: MkColors.pearlLavender,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _segmentPill(String label, int index) {
    final selected = _activeIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => _selectIndex(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? MkColors.pureWhite : Colors.transparent,
            borderRadius: MkRadii.pillAll,
          ),
          child: Center(
            child: Text(
              label,
              style: MkTypography.label.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? MkColors.primaryInk : MkColors.pearlLavender,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PdfStage extends StatelessWidget {
  const _PdfStage({required this.byteLength});

  final int byteLength;

  @override
  Widget build(BuildContext context) {
    final kb = (byteLength / 1024).round();
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: MkColors.softViolet.withValues(alpha: 0.24),
                shape: BoxShape.circle,
                border: Border.all(
                  color: MkColors.pearlLavender.withValues(alpha: 0.4),
                ),
              ),
              child: const Icon(
                Icons.picture_as_pdf_rounded,
                size: 30,
                color: MkColors.champagne,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Encrypted PDF Document',
              style: MkTypography.cardTitle.copyWith(color: MkColors.pureWhite),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: MkColors.pureWhite.withValues(alpha: 0.12),
                borderRadius: MkRadii.pillAll,
              ),
              child: Text(
                '$kb KB verified in memory',
                style: MkTypography.caption.copyWith(
                  color: MkColors.champagne,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Stored encrypted in Miss Karnataka servers and kept strictly in volatile memory during this preview.',
              textAlign: TextAlign.center,
              style: MkTypography.caption.copyWith(
                color: MkColors.pearlLavender,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyOrErrorStage extends StatelessWidget {
  const _EmptyOrErrorStage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.visibility_off_outlined,
              size: 34,
              color: MkColors.champagne,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: MkTypography.body.copyWith(color: MkColors.pearlLavender),
            ),
          ],
        ),
      ),
    );
  }
}
