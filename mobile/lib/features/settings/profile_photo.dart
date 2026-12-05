import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Takes a photo and copies it out of the picker's temporary file into the
/// documents directory, so it survives a restart (R32). null = cancelled.
Future<String?> takeProfilePhoto() async {
  final picked = await ImagePicker().pickImage(
    source: ImageSource.camera,
    maxWidth: 800,
  );
  if (picked == null) return null; // the user pressed Cancel
  final dir = await getApplicationDocumentsDirectory();
  // A new name each time, so Image.file does not show the cached old photo.
  final name = 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
  final saved = await File(picked.path).copy('${dir.path}/$name');
  return saved.path;
}
