import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:trusttag_admin/resource/resource.dart';

class Base64ImageWidget extends StatelessWidget {
  final String? base64String;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final IconData placeholderIcon;
  final Color placeholderColor;
  final Color placeholderBg;
  final bool enableZoomOnClick;
  final String? previewTitle;

  const Base64ImageWidget({
    super.key,
    required this.base64String,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholderIcon = Icons.inventory_2_outlined,
    this.placeholderColor = AppColors.textMuted,
    this.placeholderBg = AppColors.background,
    this.enableZoomOnClick = false,
    this.previewTitle,
  });

  static Uint8List? decodeBase64(String? source) {
    if (source == null || source.trim().isEmpty) return null;
    try {
      var clean = source.trim();
      if (clean.contains(',')) {
        clean = clean.split(',').last;
      }
      clean = clean.replaceAll(RegExp(r'\s+'), '');
      // Pad string if needed
      final mod = clean.length % 4;
      if (mod > 0) {
        clean += '=' * (4 - mod);
      }
      return base64Decode(clean);
    } catch (_) {
      return null;
    }
  }

  void _showZoomDialog(BuildContext context, Uint8List bytes) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 800, maxHeight: 700),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.lg,
                  vertical: AppSizes.md,
                ),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColors.border),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      previewTitle ?? 'Image Preview',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppColors.textSecondary),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
              ),
              // Image View
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.all(AppSizes.lg),
                  child: InteractiveViewer(
                    maxScale: 4.0,
                    child: Image.memory(
                      bytes,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bytes = decodeBase64(base64String);

    Widget imageContent;
    if (bytes != null && bytes.isNotEmpty) {
      imageContent = Image.memory(
        bytes,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
      );

      if (enableZoomOnClick) {
        imageContent = MouseRegion(
          cursor: SystemMouseCursors.zoomIn,
          child: GestureDetector(
            onTap: () => _showZoomDialog(context, bytes),
            child: imageContent,
          ),
        );
      }
    } else {
      imageContent = _buildPlaceholder();
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: imageContent,
      );
    }

    return imageContent;
  }

  Widget _buildPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: placeholderBg,
      child: Center(
        child: Icon(
          placeholderIcon,
          size: (width != null && height != null)
              ? (width! < height! ? width! * 0.45 : height! * 0.45)
              : 24,
          color: placeholderColor,
        ),
      ),
    );
  }
}
