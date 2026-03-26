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

class _EmployeeAnnouncementScreenState extends State<EmployeeAnnouncementScreen> {
  final dbRef = FirebaseDatabase.instance.ref().child("announcements");
  List<Map<dynamic, dynamic>> announcements = [];
  StreamSubscription? _sub;
  bool _isLoading = true;

  final Color primaryBlue = const Color(0xFF0D47A1);
  final Color bgGray = const Color(0xFFF8FAFC);
  final Color textDark = const Color(0xFF1E293B);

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
        developer.log("Error parsing announcement data", name: 'EmployeeAnnouncement', error: e);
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
      developer.log("Exception launching URL", name: 'EmployeeAnnouncement', error: e);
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

  Widget _buildMediaAttachment(String fileType, String fileUrl) {
    if (fileType == "image") {
      return Container(
        margin: const EdgeInsets.only(top: 16),
        width: double.infinity,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.network(fileUrl, fit: BoxFit.cover, loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(height: 200, color: Colors.grey.shade200, child: const Center(child: CircularProgressIndicator()));
          }),
        ),
      );
    } else if (fileType == "video") {
      return GestureDetector(
        onTap: () => _safeLaunchUrl(fileUrl),
        child: Container(
          margin: const EdgeInsets.only(top: 16),
          height: 80,
          decoration: BoxDecoration(gradient: LinearGradient(colors: [primaryBlue, Colors.blue.shade400]), borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: primaryBlue.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))]),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 40),
              SizedBox(width: 12),
              Text("Play Video Attachment", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGray,
      appBar: AppBar(
        title: const Text("Company Board", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: primaryBlue))
          : announcements.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.campaign_outlined, size: 80, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      Text("You're all caught up!", style: TextStyle(fontSize: 18, color: Colors.grey.shade500, fontWeight: FontWeight.w600)),
                    ],
                  ),
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  itemCount: announcements.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 20),
                  itemBuilder: (context, index) {
                    final ann = announcements[index];
                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [BoxShadow(color: Colors.blueGrey.withOpacity(0.08), blurRadius: 24, offset: const Offset(0, 10))],
                      ),
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header: Avatar & Info
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: primaryBlue.withOpacity(0.1),
                                child: Text(
                                  (ann['managerName'] ?? 'A')[0].toUpperCase(),
                                  style: TextStyle(color: primaryBlue, fontWeight: FontWeight.bold, fontSize: 20),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(ann['managerName'] ?? 'Management', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textDark)),
                                    const SizedBox(height: 2),
                                    Text(_formatTimestamp(ann['timestamp'] ?? 0), style: TextStyle(color: Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.w500)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          
                          // Title
                          Text(ann['title'] ?? 'No Title', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: textDark, letterSpacing: -0.5)),
                          const SizedBox(height: 12),
                          
                          // Message
                          Text(ann['message'] ?? '', style: TextStyle(fontSize: 15, color: Colors.blueGrey.shade700, height: 1.5)),
                          
                          // Attachments
                          if (ann['fileUrl'] != null && ann['fileUrl'] != "")
                            _buildMediaAttachment(ann['fileType'] ?? '', ann['fileUrl']),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}