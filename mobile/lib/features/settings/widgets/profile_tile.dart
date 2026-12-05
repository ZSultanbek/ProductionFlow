import 'dart:io';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:productionflow/core/widgets/confirm_dialog.dart';
import 'package:productionflow/features/auth/user.dart';
import 'package:productionflow/features/settings/profile_photo.dart';
import 'package:productionflow/features/settings/settings_model.dart';
import 'package:provider/provider.dart';

/// The account, with the profile photo and the button that takes a new one.
class ProfileTile extends StatelessWidget {
  const ProfileTile({super.key, required this.user, required this.photoPath});

  /// null while the account is still loading.
  final User? user;
  final String? photoPath;

  /// R31: the permission is asked at the tap, and every answer is handled.
  Future<void> _takePhoto(BuildContext context) async {
    final settings = context.read<SettingsModel>();
    final messenger = ScaffoldMessenger.of(context);
    final status = await Permission.camera.request();
    switch (status) {
      case PermissionStatus.granted || PermissionStatus.limited:
        final path = await takeProfilePhoto();
        if (path != null) await settings.setPhotoPath(path);
      case PermissionStatus.denied || PermissionStatus.provisional:
        messenger.showSnackBar(
          const SnackBar(content: Text('The camera is needed for a photo')),
        );
      case PermissionStatus.restricted:
        messenger.showSnackBar(
          const SnackBar(content: Text('The camera is blocked on this device')),
        );
      case PermissionStatus.permanentlyDenied:
        // Android will not ask again: only the system settings can allow it.
        if (!context.mounted) return;
        final open = await confirm(
          context,
          title: 'The camera is off',
          message: 'Allow the camera in Settings to take a photo.',
          action: 'Open Settings',
        );
        if (open) await openAppSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = this.user;
    final photoPath = this.photoPath;
    return ListTile(
      leading: CircleAvatar(
        foregroundImage: photoPath == null ? null : FileImage(File(photoPath)),
        child: const Icon(Icons.person),
      ),
      title: Text(user?.displayName ?? 'Signed in'),
      subtitle: user == null ? null : Text(user.email),
      trailing: IconButton(
        tooltip: 'Take a profile photo',
        icon: const Icon(Icons.photo_camera_outlined),
        onPressed: () => _takePhoto(context),
      ),
    );
  }
}
