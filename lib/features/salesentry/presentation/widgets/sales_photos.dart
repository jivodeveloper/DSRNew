import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jivodsr/core/theme/app_colors.dart';
import 'package:jivodsr/core/theme/app_text_styles.dart';
import 'package:jivodsr/core/widgets/status_pill.dart';

final salesImagePickerProvider = Provider<ImagePicker>((ref) => ImagePicker());

class SalesPhoto {
  const SalesPhoto({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

class SalesPhotos extends ConsumerStatefulWidget {
  const SalesPhotos({
    super.key,
    required this.photos,
    required this.onChanged,
    required this.onPickingChanged,
    this.requiredPhotoCount = 2,
    this.photoLabels,
    this.title = 'Sale photos',
    this.cameraOnly = false,
  });

  final List<SalesPhoto?> photos;
  final void Function(int index, SalesPhoto? photo) onChanged;
  final ValueChanged<bool> onPickingChanged;
  final int requiredPhotoCount;
  final List<String>? photoLabels;
  final String title;
  final bool cameraOnly;

  String label(int index) => photoLabels?[index] ?? 'Photo ${index + 1}';

  @override
  ConsumerState<SalesPhotos> createState() => _SalesPhotosState();
}

class _SalesPhotosState extends ConsumerState<SalesPhotos> {
  int? _picking;

  Future<void> _pick(int index) async {
    if (_picking != null) return;
    setState(() => _picking = index);
    widget.onPickingChanged(true);
    try {
      final source = widget.cameraOnly
          ? ImageSource.camera
          : await showModalBottomSheet<ImageSource>(
              context: context,
              showDragHandle: true,
              backgroundColor: AppColors.card,
              builder: (context) => SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Add ${widget.label(index)}',
                        style: AppTextStyles.cardTitle,
                      ),
                      const SizedBox(height: 12),
                      for (final source in ImageSource.values) ...[
                        _SourceTile(
                          source: source,
                          onTap: () => Navigator.pop(context, source),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
              ),
            );
      if (!mounted || source == null) return;
      final photo = await ref
          .read(salesImagePickerProvider)
          .pickImage(
            source: source,
            maxWidth: 1600,
            maxHeight: 1600,
            imageQuality: 80,
            requestFullMetadata: false,
          );
      if (!mounted || photo == null) return;
      if (await photo.length() > 5 * 1024 * 1024) {
        if (mounted) _showError('Choose a photo of 5 MB or smaller.');
        return;
      }
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      widget.onChanged(index, SalesPhoto(name: photo.name, bytes: bytes));
    } catch (_) {
      if (mounted) _showError('Unable to attach photo. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _picking = null);
        widget.onPickingChanged(false);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final requiredCount = widget.photos
        .take(widget.requiredPhotoCount)
        .whereType<SalesPhoto>()
        .length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(widget.title, style: AppTextStyles.cardTitle),
                  ),
                  requiredCount == widget.requiredPhotoCount
                      ? StatusPill(
                          label:
                              '$requiredCount/${widget.requiredPhotoCount} required',
                          icon: Icons.check_circle_outline,
                        )
                      : StatusPill(
                          label:
                              '$requiredCount/${widget.requiredPhotoCount} required',
                          icon: Icons.photo_camera_outlined,
                          tone: PillTone.warn,
                        ),
                ],
              ),
              const SizedBox(height: 10),
              if (widget.photoLabels != null) ...[
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (var index = 0; index < widget.photos.length; index++)
                      SizedBox(
                        width: 84,
                        child: Column(
                          children: [
                            _tile(index),
                            const SizedBox(height: 5),
                            Text(
                              widget.label(index),
                              style: AppTextStyles.caption,
                              textAlign: TextAlign.center,
                            ),
                            Text(
                              index < widget.requiredPhotoCount
                                  ? 'Required'
                                  : 'Optional',
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Camera photos · Up to 5 MB each',
                  style: AppTextStyles.caption,
                ),
              ] else
                Row(
                  children: [
                    for (var index = 0; index < 3; index++) ...[
                      if (index > 0) const SizedBox(width: 8),
                      _tile(index),
                    ],
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Photo 1 & 2 required.\nCamera or gallery · Up to 5 MB.',
                        style: AppTextStyles.caption.copyWith(height: 1.4),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(int index) {
    final photo = widget.photos[index];
    final label = widget.label(index);
    final isRequired = index < widget.requiredPhotoCount;

    return SizedBox.square(
      dimension: 60,
      child: Material(
        color: photo != null
            ? AppColors.card
            : isRequired
            ? AppColors.activeBg
            : AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: photo != null || isRequired
                ? AppColors.okBorder
                : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            InkWell(
              key: ValueKey('sales-photo-$index'),
              onTap: _picking == null ? () => _pick(index) : null,
              child: Semantics(
                label: '${photo == null ? 'Add' : 'Replace'} $label',
                button: true,
                child: _picking == index
                    ? const Center(
                        child: SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : photo == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_outlined,
                            color: isRequired
                                ? AppColors.activeFg
                                : AppColors.textMuted,
                            size: 20,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${index + 1}',
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: isRequired
                                  ? AppColors.activeFg
                                  : AppColors.textMuted,
                            ),
                          ),
                        ],
                      )
                    : Image.memory(
                        photo.bytes,
                        fit: BoxFit.cover,
                        errorBuilder: (_, error, stack) =>
                            const Icon(Icons.image_outlined),
                      ),
              ),
            ),
            if (photo != null)
              Positioned(
                top: 2,
                right: 2,
                child: Tooltip(
                  message: 'Remove $label',
                  child: Material(
                    color: AppColors.card,
                    shape: const CircleBorder(
                      side: BorderSide(color: AppColors.border),
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _picking == null
                          ? () => widget.onChanged(index, null)
                          : null,
                      child: const Padding(
                        padding: EdgeInsets.all(3),
                        child: Icon(
                          Icons.close,
                          size: 12,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({required this.source, required this.onTap});

  final ImageSource source;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final camera = source == ImageSource.camera;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: AppColors.border),
    );

    return Material(
      color: AppColors.card,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(
                camera
                    ? Icons.camera_alt_outlined
                    : Icons.photo_library_outlined,
                size: 20,
                color: AppColors.activeFg,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  camera ? 'Take photo' : 'Choose from gallery',
                  style: AppTextStyles.label,
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
