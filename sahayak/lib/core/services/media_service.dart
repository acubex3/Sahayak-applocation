import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../widgets/common.dart';
import 'permission_service.dart';

enum ImageChoice { camera, gallery, remove }

class ProfilePhotoResult {
  const ProfilePhotoResult({this.filePath, this.removed = false});
  final String? filePath;
  final bool removed;
}

/// Bottom sheet to choose where an image comes from.
Future<ImageChoice?> showImageSourceSheet(
  BuildContext context, {
  bool allowRemove = false,
  String title = 'Choose photo',
}) {
  return showModalBottomSheet<ImageChoice>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(
                Icons.photo_camera_outlined,
                color: AppColors.primary,
              ),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageChoice.camera),
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.primary,
              ),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageChoice.gallery),
            ),
            if (allowRemove)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppColors.error,
                ),
                title: const Text(
                  'Remove photo',
                  style: TextStyle(color: AppColors.error),
                ),
                onTap: () => Navigator.pop(ctx, ImageChoice.remove),
              ),
          ],
        ),
      ),
    ),
  );
}

class MediaService {
  MediaService._();

  static const int maxDocumentBytes = 5 * 1024 * 1024;
  static const List<String> documentExtensions = ['pdf', 'jpg', 'jpeg', 'png'];

  /// Picks an image. Camera asks for the camera permission first; the gallery
  /// uses the system photo picker (no storage permission needed).
  static Future<XFile?> pickImage(
    BuildContext context,
    ImageSource source,
  ) async {
    if (source == ImageSource.camera) {
      final ok = await PermissionService.ensure(context, AppPermission.camera);
      if (!ok) return null;
    }
    try {
      return await ImagePicker().pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 1600,
      );
    } catch (_) {
      if (context.mounted) {
        showToast(context, 'Could not open the picker. Please try again.');
      }
      return null;
    }
  }

  /// Complete profile photo flow:
  /// 1. Choose camera, gallery, or remove existing photo
  /// 2. Open interactive crop screen (zoom, reposition, circular/square crop)
  /// 3. Compress image appropriately before upload
  /// 4. Show preview confirmation before saving
  static Future<ProfilePhotoResult?> pickCropAndPreviewProfilePhoto(
    BuildContext context, {
    bool hasExisting = false,
    bool circular = true,
  }) async {
    final choice = await showImageSourceSheet(
      context,
      allowRemove: hasExisting,
      title: hasExisting ? 'Update profile photo' : 'Add profile photo',
    );
    if (choice == null || !context.mounted) return null;

    if (choice == ImageChoice.remove) {
      return const ProfilePhotoResult(removed: true);
    }

    final source = choice == ImageChoice.camera
        ? ImageSource.camera
        : ImageSource.gallery;
    final picked = await pickImage(context, source);
    if (picked == null || !context.mounted) return null;

    final cropped = await _cropImage(
      context,
      picked.path,
      circular: circular,
    );
    if (cropped == null || !context.mounted) return null;

    final compressedPath = await _compressImage(cropped.path);
    if (!context.mounted) return null;

    final confirmed = await _showPreviewDialog(
      context,
      compressedPath,
      circular: circular,
    );
    if (confirmed != true) return null;

    return ProfilePhotoResult(filePath: compressedPath);
  }

  static Future<CroppedFile?> _cropImage(
    BuildContext context,
    String sourcePath, {
    required bool circular,
  }) async {
    try {
      return await ImageCropper().cropImage(
        sourcePath: sourcePath,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Profile Photo',
            toolbarColor: AppColors.primary,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: AppColors.primary,
            cropStyle: circular ? CropStyle.circle : CropStyle.rectangle,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
          ),
          IOSUiSettings(
            title: 'Crop Profile Photo',
            cropStyle: circular ? CropStyle.circle : CropStyle.rectangle,
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
          ),
          WebUiSettings(
            context: context,
            presentStyle: WebPresentStyle.dialog,
            initialAspectRatio: 1,
            checkOrientation: true,
          ),
        ],
      );
    } catch (_) {
      if (context.mounted) {
        showToast(context, 'Could not open image cropper. Please try another photo.');
      }
      return null;
    }
  }

  static Future<String> _compressImage(String path) async {
    try {
      final dir = await getTemporaryDirectory();
      final outPath =
          '${dir.path}/sahayak_profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final result = await FlutterImageCompress.compressAndGetFile(
        path,
        outPath,
        minWidth: 512,
        minHeight: 512,
        quality: 82,
        format: CompressFormat.jpeg,
      );
      return result?.path ?? path;
    } catch (_) {
      return path;
    }
  }

  static Future<bool?> _showPreviewDialog(
    BuildContext context,
    String filePath, {
    required bool circular,
  }) {
    final sizeBytes = File(filePath).existsSync()
        ? File(filePath).lengthSync()
        : 0;
    final sizeLabel = sizeBytes > 0
        ? 'Compressed (${(sizeBytes / 1024).round()} KB)'
        : 'Ready to upload';

    return showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Preview Profile Photo', style: AppText.h2),
              const SizedBox(height: 6),
              Text(sizeLabel, style: AppText.caption),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(circular ? 90 : 16),
                child: Image.file(
                  File(filePath),
                  width: 160,
                  height: 160,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Retake',
                      variant: AppButtonVariant.outline,
                      onPressed: () => Navigator.pop(ctx, false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton(
                      label: 'Use Photo',
                      onPressed: () => Navigator.pop(ctx, true),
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

  /// Picks a PDF / JPG / PNG up to 5 MB. Returns null when cancelled or invalid.
  static Future<PickedDocument?> pickDocument(BuildContext context) async {
    try {
      final f = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: documentExtensions,
      );
      if (f == null) return null;
      final ext = (f.extension ?? '').toLowerCase();
      if (!documentExtensions.contains(ext)) {
        if (context.mounted) {
          showToast(context, 'Unsupported file type. Use PDF, JPG or PNG.');
        }
        return null;
      }
      final sizeBytes = f.lengthSync() ?? await f.length() ?? 0;
      if (sizeBytes > maxDocumentBytes) {
        if (context.mounted) {
          showToast(context, 'File is too large. Maximum size is 5 MB.');
        }
        return null;
      }
      if (f.path == null) return null;
      return PickedDocument(f.path!, f.name, sizeBytes);
    } catch (_) {
      if (context.mounted) {
        showToast(context, 'Could not read that file. Please try another.');
      }
      return null;
    }
  }

  /// Turns GPS coordinates into a readable street address.
  /// Returns null when the platform geocoder has no result or is unavailable.
  static Future<String?> addressFromPosition(Position pos) async {
    return addressFromCoordinates(pos.latitude, pos.longitude);
  }

  static Future<String?> addressFromCoordinates(double latitude, double longitude) async {
    try {
      final marks = await Geocoding().placemarkFromCoordinates(
        latitude,
        longitude,
      );
      if (marks.isEmpty) return null;
      final p = marks.first;
      final parts = [
        p.street,
        p.subLocality,
        p.locality,
        p.administrativeArea,
        p.postalCode,
      ]
          .whereType<String>()
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toSet()
          .toList();
      return parts.isEmpty ? null : parts.join(', ');
    } catch (_) {
      return null;
    }
  }

  /// Gets the current GPS position after asking for permission.
  /// Returns null when denied or GPS is off (callers fall back to manual entry).
  static Future<Position?> currentPosition(BuildContext context) async {
    final ok = await PermissionService.ensure(context, AppPermission.location);
    if (!ok) return null;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (context.mounted) {
          showToast(
            context,
            'GPS is off. Turn it on or enter the address manually.',
          );
        }
        return null;
      }
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (_) {
      if (context.mounted) {
        showToast(context, 'Could not get your location. Enter it manually.');
      }
      return null;
    }
  }
}

class PickedDocument {
  const PickedDocument(this.path, this.name, this.sizeBytes);
  final String path;
  final String name;
  final int sizeBytes;

  bool get isImage {
    final n = name.toLowerCase();
    return n.endsWith('.jpg') || n.endsWith('.jpeg') || n.endsWith('.png');
  }

  String get sizeLabel => sizeBytes >= 1024 * 1024
      ? '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB'
      : '${(sizeBytes / 1024).round()} KB';
}
