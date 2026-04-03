import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/firestore_service.dart';
import '../../services/in_app_notification_service.dart';
import '../../widgets/app_shell.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.notificationService,
    required this.firestoreService,
  });

  final InAppNotificationService notificationService;
  final FirestoreService firestoreService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  bool _isLoggingOut = false;
  bool _isUploadingPhoto = false;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final userId = user?.uid;

    return AnimatedBuilder(
      animation: widget.notificationService,
      builder: (context, _) => AppShell(
        title: 'Profile',
        currentIndex: 3,
        child: userId == null
            ? const Center(child: Text('Sign in to view your profile'))
            : StreamBuilder<Map<String, dynamic>?>(
                stream: widget.firestoreService.streamUserProfile(userId),
                builder: (context, snapshot) {
                  final profile = snapshot.data ?? <String, dynamic>{};
                  final email = (profile['email'] as String?)?.trim().isNotEmpty == true
                      ? profile['email'] as String
                      : (user?.email ?? 'No email');
                  final name = (profile['name'] as String?)?.trim().isNotEmpty == true
                      ? profile['name'] as String
                      : ((user?.displayName?.trim().isNotEmpty == true)
                          ? user!.displayName!
                          : 'Guest User');
                  final photoBase64 = profile['photoBase64'] as String?;

                  return ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  CircleAvatar(
                                    radius: 42,
                                    backgroundColor: const Color(0xFFFFD9C5),
                                    backgroundImage:
                                        _profileImageProvider(photoBase64),
                                    child: _profileImageProvider(photoBase64) == null
                                        ? const Icon(Icons.person, size: 38, color: Color(0xFF8A4C12))
                                        : null,
                                  ),
                                  Positioned(
                                    right: -4,
                                    bottom: -4,
                                    child: Material(
                                      color: const Color(0xFFB07A4D),
                                      shape: const CircleBorder(),
                                      child: InkWell(
                                        customBorder: const CircleBorder(),
                                        onTap: _isUploadingPhoto
                                            ? null
                                            : () => _showPhotoSourceSheet(userId),
                                        child: Padding(
                                          padding: const EdgeInsets.all(10),
                                          child: _isUploadingPhoto
                                              ? const SizedBox(
                                                  width: 18,
                                                  height: 18,
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: Colors.white,
                                                  ),
                                                )
                                              : const Icon(
                                                  Icons.camera_alt_outlined,
                                                  color: Colors.white,
                                                  size: 18,
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(name, style: Theme.of(context).textTheme.titleLarge),
                              const SizedBox(height: 4),
                              Text(email),
                              const SizedBox(height: 10),
                              Text(
                                'Tap the camera icon to upload from gallery or choose an image file.',
                                style: Theme.of(context).textTheme.bodySmall,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Card(
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(Icons.notifications_none),
                              title: const Text('Notifications'),
                              trailing: widget.notificationService.unreadCount > 0
                                  ? CircleAvatar(
                                      radius: 12,
                                      backgroundColor: const Color(0xFFB07A4D),
                                      child: Text(
                                        '${widget.notificationService.unreadCount}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    )
                                  : null,
                              onTap: () => Navigator.pushNamed(context, '/notifications'),
                            ),
                            const Divider(height: 1),
                            ListTile(
                              leading: const Icon(Icons.help_outline),
                              title: const Text('Help center'),
                              onTap: () => _showMessage(context, 'Help center is coming soon'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: _isLoggingOut ? null : () => _logout(context),
                        icon: _isLoggingOut
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.logout),
                        label: Text(_isLoggingOut ? 'Logging out...' : 'Log Out'),
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }

  ImageProvider? _profileImageProvider(String? photoBase64) {
    if (photoBase64 == null || photoBase64.trim().isEmpty) {
      return null;
    }

    try {
      return MemoryImage(base64Decode(photoBase64));
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickAndUploadPhoto(String userId) async {
    try {
      final file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 720,
        maxHeight: 720,
      );
      if (file == null || !mounted) return;

      final bytes = await file.readAsBytes();
      await _uploadPhotoBytes(userId, bytes);
    } catch (_) {
      if (!mounted) return;
      _showMessage(context, 'Could not upload photo. Please try again.');
    }
  }

  Future<void> _showPhotoSourceSheet(String userId) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Choose from gallery'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickAndUploadPhoto(userId);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.upload_file_outlined),
                  title: const Text('Choose image file'),
                  subtitle: const Text('Upload a photo from your laptop or device files'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickAndUploadPhotoFromFiles(userId);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickAndUploadPhotoFromFiles(String userId) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty || !mounted) return;

      final bytes = result.files.single.bytes;
      if (bytes == null || bytes.isEmpty) {
        _showMessage(context, 'Could not read that file. Please choose another image.');
        return;
      }

      await _uploadPhotoBytes(userId, bytes);
    } catch (_) {
      if (!mounted) return;
      _showMessage(context, 'Could not upload file. Please try again.');
    }
  }

  Future<void> _uploadPhotoBytes(String userId, List<int> bytes) async {
    try {
      setState(() => _isUploadingPhoto = true);
      final photoBase64 = base64Encode(bytes);

      await widget.firestoreService.updateUserPhoto(
        userId: userId,
        photoBase64: photoBase64,
      );

      if (!mounted) return;
      _showMessage(context, 'Profile photo updated');
    } catch (_) {
      if (!mounted) return;
      _showMessage(context, 'Could not upload photo. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isUploadingPhoto = false);
      }
    }
  }

  Future<void> _logout(BuildContext context) async {
    setState(() => _isLoggingOut = true);

    try {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    } catch (_) {
      if (!mounted) return;
      _showMessage(context, 'Could not log out. Please try again.');
      setState(() => _isLoggingOut = false);
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}
