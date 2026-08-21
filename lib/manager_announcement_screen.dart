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

class _ManagerAnnouncementScreenState extends State<ManagerAnnouncementScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  File? _selectedFile;
  String? _fileType;
  bool _isUploading = false;

  // 💎 Ultra-Premium Brand Palette
  final Color primaryDark = const Color(0xFF0A2540); // Deep Navy
  final Color primaryBlue = const Color(0xFF0F62FE); // Vibrant Blue
  final Color bgLight = const Color(0xFFF8FAFC); // Cool Off-White
  final Color textMain = const Color(0xFF0F172A); // Slate 900
  final Color textMuted = const Color(0xFF64748B); // Slate 500
  final Color successColor = const Color(0xFF10B981); // Emerald

  // 🎬 Animations
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    // Setup Entrance Animation
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  // ================= API & LOGIC (Untouched) =================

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
        "managerName": widget.managerName,
      });

      // Send notifications
      final usersRef = FirebaseDatabase.instance.ref().child("users");
      final snapshot = await usersRef.get();

      if (snapshot.exists) {
        final Map<dynamic, dynamic> users =
            snapshot.value as Map<dynamic, dynamic>;

        for (var entry in users.entries) {
          final String receiverId = entry.key.toString();

          if (entry.value is Map) {
            final Map<dynamic, dynamic> userData =
                entry.value as Map<dynamic, dynamic>;
            final String? fcmToken = userData['fcmToken']?.toString();
            final String receiverName =
                userData['username']?.toString() ?? 'Employee';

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
        _showSnackBar("Announcement broadcasted globally 🚀", isError: false);
        setState(() {
          _titleController.clear();
          _messageController.clear();
          _selectedFile = null;
          _fileType = null;
          _isUploading = false;
        });

        // Return to dashboard after brief delay
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) Navigator.pop(context);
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
        content: Text(message,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        backgroundColor: isError ? const Color(0xFFEF4444) : successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(20),
        elevation: 10,
      ),
    );
  }

  // ================= ULTRA-PREMIUM UI =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgLight,
      body: Stack(
        children: [
          // 🌌 Deep Navy Hero Header
          Container(
            height: 280,
            width: double.infinity,
            decoration: BoxDecoration(
              color: primaryDark,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(40),
                bottomRight: Radius.circular(40),
              ),
            ),
          ),

          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🔙 Custom Top Bar
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white, size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const Spacer(),
                      const Text(
                        "New Announcement",
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 18),
                      ),
                      const Spacer(flex: 2),
                    ],
                  ),
                ),

                // 📝 Title Area
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Broadcast to Company",
                        style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -1.0),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "This message will instantly ping all employees.",
                        style: TextStyle(
                            fontSize: 15,
                            color: Colors.white.withOpacity(0.7),
                            fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                // 📜 The Form Area (Animated Entrance)
                Expanded(
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: Container(
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(40),
                            topRight: Radius.circular(40),
                          ),
                        ),
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 32, vertical: 40),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Message Details",
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: textMain,
                                    letterSpacing: -0.5),
                              ),
                              const SizedBox(height: 24),

                              // Title Input
                              _buildModernTextField(
                                controller: _titleController,
                                label: "Announcement Title",
                                hint: "e.g. Server Maintenance Notice",
                                icon: Icons.campaign_rounded,
                                maxLines: 1,
                              ),
                              const SizedBox(height: 24),

                              // Message Input
                              _buildModernTextField(
                                controller: _messageController,
                                label: "Detailed Message",
                                hint: "Explain the details to the team...",
                                icon: Icons.notes_rounded,
                                maxLines: 6,
                              ),
                              const SizedBox(height: 32),

                              // Attachments Section
                              Text(
                                "Attach Media",
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: textMain,
                                    letterSpacing: -0.5),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  _buildAttachmentChip(
                                      "Image", Icons.image_rounded, "image"),
                                  const SizedBox(width: 16),
                                  _buildAttachmentChip(
                                      "Video", Icons.videocam_rounded, "video"),
                                ],
                              ),

                              // File Preview
                              if (_selectedFile != null) ...[
                                const SizedBox(height: 24),
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                      color: successColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                          color:
                                              successColor.withOpacity(0.3))),
                                  child: Row(
                                    children: [
                                      Icon(Icons.check_circle_rounded,
                                          color: successColor, size: 24),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          "Attached: ${_selectedFile!.path.split('/').last}",
                                          style: TextStyle(
                                              color: successColor,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      IconButton(
                                          icon: const Icon(Icons.close_rounded,
                                              color: Colors.redAccent),
                                          onPressed: () => setState(
                                              () => _selectedFile = null)),
                                    ],
                                  ),
                                )
                              ],

                              const SizedBox(
                                  height:
                                      100), // Bottom padding for floating button
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 🔵 Floating Submit Button (Deep Navy)
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withOpacity(0.0),
                    Colors.white,
                  ],
                  stops: const [0.0, 0.4],
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _isUploading ? null : _sendAnnouncement,
                  child: _isUploading
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.send_rounded,
                                color: Colors.white, size: 20),
                            SizedBox(width: 12),
                            Text(
                              "Broadcast Now",
                              style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.3),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= PREMIUM WIDGET BUILDERS =================

  Widget _buildModernTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w700, color: textMuted),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          style: TextStyle(
              color: textMain, fontSize: 16, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            filled: true,
            fillColor: bgLight,
            hintText: hint,
            hintStyle: TextStyle(
                color: textMuted.withOpacity(0.6),
                fontSize: 15,
                fontWeight: FontWeight.w400),
            prefixIcon: Padding(
              padding: EdgeInsets.only(
                  bottom: maxLines > 1
                      ? (maxLines * 12.0)
                      : 0), // Aligns icon to top for multiline
              child: Icon(icon, color: textMuted, size: 22),
            ),
            contentPadding: const EdgeInsets.all(20),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.grey.shade200, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: primaryBlue, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAttachmentChip(String label, IconData icon, String type) {
    bool isSelected = _fileType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => _pickFile(type),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: isSelected ? primaryBlue : Colors.white,
            border: Border.all(
              color: isSelected ? primaryBlue : Colors.grey.shade200,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? primaryBlue.withOpacity(0.3)
                    : Colors.blueGrey.withOpacity(0.04),
                blurRadius: 15,
                offset: const Offset(0, 8),
              )
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  color: isSelected ? Colors.white : textMuted, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: isSelected ? Colors.white : textMain,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
