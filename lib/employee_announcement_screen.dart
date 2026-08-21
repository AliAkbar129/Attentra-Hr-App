import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'dart:async';
import 'dart:developer' as developer;
import 'package:url_launcher/url_launcher.dart';

class EmployeeAnnouncementScreen extends StatefulWidget {
  const EmployeeAnnouncementScreen({super.key});

  @override
  State<EmployeeAnnouncementScreen> createState() =>
      _EmployeeAnnouncementScreenState();
}

class _EmployeeAnnouncementScreenState
    extends State<EmployeeAnnouncementScreen> {
  final dbRef = FirebaseDatabase.instance.ref().child("announcements");
  List<Map<dynamic, dynamic>> announcements = [];
  StreamSubscription? _sub;
  bool _isLoading = true;

  // 💎 Ultra-Premium Brand Palette
  final Color primaryDark = const Color(0xFF0A2540); // Deep Navy
  final Color primaryBlue = const Color(0xFF0F62FE); // Vibrant Blue
  final Color bgLight = const Color(0xFFF8FAFC); // Cool Off-White
  final Color textMain = const Color(0xFF0F172A); // Slate 900
  final Color textMuted = const Color(0xFF64748B); // Slate 500

  @override
  void initState() {
    super.initState();
    _sub = dbRef.onValue.listen((event) {
      try {
        final data = event.snapshot.value as Map<dynamic, dynamic>?;
        if (data != null) {
          final list = data.entries.map((e) {
            final val = e.value as Map<dynamic, dynamic>;
            val['id'] = e.key;
            return val;
          }).toList();

          list.sort((a, b) => b['timestamp'].compareTo(a['timestamp']));
          setState(() {
            announcements = list;
            _isLoading = false;
          });
        } else {
          setState(() {
            announcements = [];
            _isLoading = false;
          });
        }
      } catch (e) {
        developer.log("Error parsing announcement data",
            name: 'EmployeeAnnouncement', error: e);
        setState(() => _isLoading = false);
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _safeLaunchUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        developer.log("Could not launch $url", name: 'EmployeeAnnouncement');
      }
    } catch (e) {
      developer.log("Exception launching URL",
          name: 'EmployeeAnnouncement', error: e);
    }
  }

  String _formatTimestamp(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays > 0) return "${diff.inDays}d ago";
    if (diff.inHours > 0) return "${diff.inHours}h ago";
    if (diff.inMinutes > 0) return "${diff.inMinutes}m ago";
    return "Just now";
  }

  // ==========================================
  // ULTRA-PREMIUM UI BUILDERS
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgLight,
      body: Stack(
        children: [
          // 🌌 Deep Navy Header Background
          Container(
            height: 160,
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
                        "Company Board",
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 18),
                      ),
                      const Spacer(flex: 2), // Balances the back button
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 📜 The Feed Area
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(color: Colors.white))
                      : announcements.isEmpty
                          ? _buildEmptyState()
                          : ListView.builder(
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.only(
                                  top: 10, left: 24, right: 24, bottom: 40),
                              itemCount: announcements.length,
                              itemBuilder: (context, index) {
                                final ann = announcements[index];
                                // ✨ Creates a staggered slide-up animation for each card
                                return TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0.0, end: 1.0),
                                  duration: Duration(
                                      milliseconds: 400 +
                                          (index * 100)
                                              .clamp(0, 500)), // Staggered
                                  curve: Curves.easeOutCubic,
                                  builder: (context, value, child) {
                                    return Transform.translate(
                                      offset: Offset(0, 50 * (1 - value)),
                                      child: Opacity(
                                        opacity: value,
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: _buildAnnouncementCard(ann),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 🎨 The Custom SaaS Announcement Card
  Widget _buildAnnouncementCard(Map<dynamic, dynamic> ann) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.blueGrey.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Avatar & Info
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: primaryBlue.withOpacity(0.1),
                  shape: BoxShape.circle,
                  border: Border.all(color: primaryBlue.withOpacity(0.2)),
                ),
                child: Center(
                  child: Text(
                    (ann['managerName'] ?? 'A')[0].toUpperCase(),
                    style: TextStyle(
                        color: primaryBlue,
                        fontWeight: FontWeight.w800,
                        fontSize: 20),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ann['managerName'] ?? 'Management',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: textMain,
                          letterSpacing: -0.3),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatTimestamp(ann['timestamp'] ?? 0),
                      style: TextStyle(
                          color: textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1),
          ),

          // Title
          Text(
            ann['title'] ?? 'No Title',
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 20,
                color: textMain,
                letterSpacing: -0.5),
          ),
          const SizedBox(height: 12),

          // Message
          Text(
            ann['message'] ?? '',
            style: TextStyle(
                fontSize: 15,
                color: textMuted,
                height: 1.5,
                fontWeight: FontWeight.w400),
          ),

          // Attachments
          if (ann['fileUrl'] != null && ann['fileUrl'] != "")
            _buildMediaAttachment(ann['fileType'] ?? '', ann['fileUrl']),
        ],
      ),
    );
  }

  // 📸 Premium Media Attachments
  Widget _buildMediaAttachment(String fileType, String fileUrl) {
    if (fileType == "image") {
      return Container(
        margin: const EdgeInsets.only(top: 20),
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.network(
            fileUrl,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                height: 200,
                color: Colors.grey.shade50,
                child: Center(
                  child: CircularProgressIndicator(
                    color: primaryBlue,
                    strokeWidth: 2,
                  ),
                ),
              );
            },
          ),
        ),
      );
    } else if (fileType == "video") {
      return GestureDetector(
        onTap: () => _safeLaunchUrl(fileUrl),
        child: Container(
          margin: const EdgeInsets.only(top: 20),
          height: 70,
          decoration: BoxDecoration(
            color: primaryDark, // Deep Navy for Video pill
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: primaryDark.withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.play_circle_fill_rounded,
                  color: Colors.white, size: 28),
              SizedBox(width: 12),
              Text(
                "Watch Attached Video",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3),
              ),
            ],
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  // 📭 Premium Empty State
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: Colors.blueGrey.withOpacity(0.08),
                    blurRadius: 30,
                    offset: const Offset(0, 10))
              ],
            ),
            child: Icon(Icons.mark_email_read_outlined,
                size: 60, color: primaryBlue.withOpacity(0.5)),
          ),
          const SizedBox(height: 24),
          Text("You're all caught up!",
              style: TextStyle(
                  fontSize: 22,
                  color: textMain,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5)),
          const SizedBox(height: 8),
          Text("No new announcements from management.",
              style: TextStyle(
                  fontSize: 15, color: textMuted, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
