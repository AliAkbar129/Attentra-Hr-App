import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_database/firebase_database.dart';
import 'dart:io';
import 'dart:developer' as developer;
import 'services/notification_service.dart';

class ManagerAnnouncementScreen extends StatefulWidget {
  final String managerId;
  final String managerName;

  const ManagerAnnouncementScreen(
      {super.key, required this.managerId, required this.managerName});

  @override
  State<ManagerAnnouncementScreen> createState() =>
      _ManagerAnnouncementScreenState();
}

class _ManagerAnnouncementScreenState extends State<ManagerAnnouncementScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  File? _selectedFile;
  String? _fileType;
  bool _isUploading = false;

  // Premium Colors matching your Login Screen
  final Color primaryBlue = const Color(0xFF0D47A1);
  final Color bgGray = const Color(0xFFF8FAFC);
  final Color textDark = const Color(0xFF1E293B);

  Future<void> _pickFile(String type) async {
    try {
      final picker = ImagePicker();
      XFile? file;

      if (type == "image") {
        file = await picker.pickImage(source: ImageSource.gallery);
      } else if (type == "video") {
        file = await picker.pickVideo(source: ImageSource.gallery);
      }

      if (file != null) {
        setState(() {
          _selectedFile = File(file!.path);
          _fileType = type;
        });
      }
    } catch (e) {
      developer.log("Error picking file",
          name: 'ManagerAnnouncement', error: e);
    }
  }

  Future<String?> _uploadFile(File file, String fileType) async {
    try {
      String extension = file.path.split('.').last;
      final ref = FirebaseStorage.instance.ref().child(
          'announcements/${DateTime.now().millisecondsSinceEpoch}.$extension');

      final uploadTask = ref.putFile(file);
      final snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      developer.log("File upload failed",
          name: 'ManagerAnnouncement', error: e);
      return null;
    }
  }

  Future<void> _sendAnnouncement() async {
    final title = _titleController.text.trim();
    final message = _messageController.text.trim();

    if (title.isEmpty || message.isEmpty) {
      _showSnackBar("Title and message cannot be empty", isError: true);
      return;
    }

    setState(() => _isUploading = true);

    try {
      String? fileUrl;
      if (_selectedFile != null && _fileType != null) {
        fileUrl = await _uploadFile(_selectedFile!, _fileType!);
      }

      final dbRef = FirebaseDatabase.instance.ref().child("announcements");
      final newAnnRef = dbRef.push();

      await newAnnRef.set({
        "title": title,
        "message": message,
        "fileUrl": fileUrl ?? "",
        "fileType": _fileType ?? "",
        "timestamp": DateTime.now().millisecondsSinceEpoch,
        "managerId": widget.managerId,
        "managerName": widget.managerName, // Saving name for the feed UI
      });

      // Send notifications
      final usersRef = FirebaseDatabase.instance.ref().child("users");
      final snapshot = await usersRef.get();

      if (snapshot.exists) {
        final Map<dynamic, dynamic> users =
            snapshot.value as Map<dynamic, dynamic>;

        // ✅ Replaced the dangerous .forEach with a proper async for-loop
        for (var entry in users.entries) {
          final String receiverId = entry.key.toString();

          if (entry.value is Map) {
            final Map<dynamic, dynamic> userData =
                entry.value as Map<dynamic, dynamic>;
            final String? fcmToken = userData['fcmToken']?.toString();
            final String receiverName =
                userData['username']?.toString() ?? 'Employee'; // Null safety

            if (fcmToken != null &&
                fcmToken.isNotEmpty &&
                receiverId != widget.managerId) {
              await NotificationService.sendNotification(
                widget.managerId,
                widget.managerName,
                receiverId,
                receiverName,
                "New Announcement: $title",
                message,
                isRequired: true,
              );
            }
          }
        }
      }

      if (mounted) {
        _showSnackBar("Announcement broadcasted globally 🚀");
        setState(() {
          _titleController.clear();
          _messageController.clear();
          _selectedFile = null;
          _fileType = null;
          _isUploading = false;
        });
      }
    } catch (e) {
      developer.log("Critical error", name: 'ManagerAnnouncement', error: e);
      if (mounted) {
        _showSnackBar("Failed to send announcement", isError: true);
        setState(() => _isUploading = false);
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(message, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isError ? Colors.redAccent : Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGray,
      appBar: AppBar(
        title: const Text("New Announcement",
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Broadcast to Company",
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: textDark,
                    letterSpacing: -0.5),
              ),
              const SizedBox(height: 8),
              Text(
                "This message will instantly ping all employees.",
                style: TextStyle(fontSize: 14, color: Colors.blueGrey.shade400),
              ),
              const SizedBox(height: 30),

              // Title Input
              _buildModernTextField(
                controller: _titleController,
                label: "Announcement Title",
                icon: Icons.campaign_rounded,
                maxLines: 1,
              ),
              const SizedBox(height: 20),

              // Message Input
              _buildModernTextField(
                controller: _messageController,
                label: "Detailed Message",
                icon: Icons.notes_rounded,
                maxLines: 5,
              ),
              const SizedBox(height: 30),

              // Attachments Section
              Text("Attach Media",
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textDark)),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildAttachmentChip("Image", Icons.image_rounded, "image"),
                  const SizedBox(width: 12),
                  _buildAttachmentChip(
                      "Video", Icons.videocam_rounded, "video"),
                ],
              ),

              // File Preview
              if (_selectedFile != null) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.shade200)),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_rounded,
                          color: Colors.green.shade600),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(
                              "Attached: ${_selectedFile!.path.split('/').last}",
                              style: TextStyle(
                                  color: Colors.green.shade800,
                                  fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis)),
                      IconButton(
                          icon: const Icon(Icons.close, color: Colors.red),
                          onPressed: () =>
                              setState(() => _selectedFile = null)),
                    ],
                  ),
                )
              ],

              const SizedBox(height: 40),

              // Send Button
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  onPressed: _isUploading ? null : _sendAnnouncement,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    elevation: 10,
                    shadowColor: primaryBlue.withOpacity(0.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isUploading
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 3))
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.send_rounded, color: Colors.white),
                            SizedBox(width: 12),
                            Text("Broadcast Now",
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white)),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernTextField(
      {required TextEditingController controller,
      required String label,
      required IconData icon,
      int maxLines = 1}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.blueGrey.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, 10))
        ],
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        style: TextStyle(
            color: textDark, fontSize: 16, fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          hintText: label,
          hintStyle: TextStyle(color: Colors.grey.shade400),
          prefixIcon: Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Icon(icon, color: primaryBlue.withOpacity(0.6))),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: BorderSide.none),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.all(20),
        ),
      ),
    );
  }

  Widget _buildAttachmentChip(String label, IconData icon, String type) {
    bool isSelected = _fileType == type;
    return Expanded(
      child: InkWell(
        onTap: () => _pickFile(type),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? primaryBlue.withOpacity(0.1) : Colors.white,
            border: Border.all(
                color: isSelected ? primaryBlue : Colors.grey.shade200,
                width: 2),
            borderRadius: BorderRadius.circular(16),
            boxShadow: isSelected
                ? []
                : [
                    BoxShadow(
                        color: Colors.blueGrey.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 5))
                  ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: isSelected ? primaryBlue : Colors.blueGrey),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isSelected ? primaryBlue : Colors.blueGrey)),
            ],
          ),
        ),
      ),
    );
  }
}
