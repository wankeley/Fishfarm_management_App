import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../models/chat_message_model.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/chat_repository.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatRepository _chatRepository = ChatRepository();
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();

  List<ChatMessage> _messages = [];
  bool _isLoading = true;
  bool _isUploading = false;
  File? _selectedImageFile;

  final List<String> _quickPrompts = [
    '🔍 Check Fish Disease Symptoms',
    '💧 Water pH Drop Treatment',
    '🍽 Optimal Feed Ratio Guide',
    '🧪 High Ammonia Prevention',
  ];

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.currentUser?.id ?? '00000000-0000-0000-0000-000000000000';

    try {
      final msgs = await _chatRepository.getMessages(userId);
      if (mounted) {
        setState(() {
          _messages = msgs.isEmpty ? _getInitialWelcomeMessages() : msgs;
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages = _getInitialWelcomeMessages();
          _isLoading = false;
        });
      }
    }
  }

  List<ChatMessage> _getInitialWelcomeMessages() {
    return [
      ChatMessage(
        id: 'msg-welcome-1',
        senderId: 'vet-ai-consultant',
        content: 'Hello! I am your AI Aquaculture & Veterinary Specialist 🐟🩺\nHow can I assist your fish farm today?',
        timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
      ),
    ];
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSendText([String? predefinedText]) async {
    final text = predefinedText ?? _textController.text.trim();
    if (text.isEmpty && _selectedImageFile == null) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final senderId = authProvider.currentUser?.id ?? '00000000-0000-0000-0000-000000000000';

    if (predefinedText == null) {
      _textController.clear();
    }

    final userMsg = ChatMessage(
      id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
      senderId: senderId,
      content: text,
      imageUrl: _selectedImageFile != null ? 'local:${_selectedImageFile!.path}' : null,
      messageType: _selectedImageFile != null ? MessageType.image : MessageType.text,
      timestamp: DateTime.now(),
    );

    setState(() {
      _isUploading = true;
    });

    try {
      if (_selectedImageFile != null) {
        await _chatRepository.sendImageMessage(senderId, _selectedImageFile!);
      } else {
        await _chatRepository.sendTextMessage(senderId, text);
      }
      await _loadMessages();
    } catch (e) {
      debugPrint('Error sending message: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _selectedImageFile = null;
        });
        _scrollToBottom();
      }
    }
  }

  Future<void> _handlePickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1200,
      );

      if (pickedFile != null) {
        setState(() {
          _selectedImageFile = File(pickedFile.path);
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = Provider.of<AuthProvider>(context, listen: false).currentUser?.id ?? '00000000-0000-0000-0000-000000000000';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          // Vet Header Bar (Dark Glassmorphism)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B).withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFF06B6D4).withValues(alpha: 0.2),
                  child: const Icon(Icons.support_agent_rounded, color: Color(0xFF06B6D4)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Farmer-Vet AI Consultant',
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Row(
                        children: [
                          Container(width: 6, height: 6, decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Online • Instant Diagnostics & Photo Inspection',
                              style: GoogleFonts.poppins(fontSize: 11, color: Colors.white60),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Messages List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF06B6D4)))
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      return _buildChatBubble(msg, currentUserId);
                    },
                  ),
          ),

          // Quick Diagnostic Prompt Chips (Dark Glassmorphism)
          Container(
            height: 40,
            margin: const EdgeInsets.symmetric(vertical: 6),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _quickPrompts.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    backgroundColor: const Color(0xFF1E293B).withValues(alpha: 0.9),
                    side: BorderSide(color: const Color(0xFF06B6D4).withValues(alpha: 0.4)),
                    label: Text(
                      _quickPrompts[index],
                      style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF06B6D4)),
                    ),
                    onPressed: () => _handleSendText(_quickPrompts[index]),
                  ),
                );
              },
            ),
          ),

          // Selected Image Preview Badge
          if (_selectedImageFile != null)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(_selectedImageFile!, width: 50, height: 50, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Photo attached for Vet review',
                      style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.cancel_rounded, color: Colors.redAccent),
                    onPressed: () => setState(() => _selectedImageFile = null),
                  ),
                ],
              ),
            ),

          // Chat Input Area (Dark Glassmorphism)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B).withValues(alpha: 0.90),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.photo_camera_rounded, color: Color(0xFF06B6D4)),
                  onPressed: () => _handlePickImage(ImageSource.camera),
                ),
                IconButton(
                  icon: const Icon(Icons.image_outlined, color: Color(0xFF06B6D4)),
                  onPressed: () => _handlePickImage(ImageSource.gallery),
                ),
                Expanded(
                  child: TextField(
                    controller: _textController,
                    style: GoogleFonts.poppins(fontSize: 14, color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Ask vet or describe symptoms...',
                      hintStyle: GoogleFonts.poppins(color: Colors.white38, fontSize: 13),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onSubmitted: (_) => _handleSendText(),
                  ),
                ),
                Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFF0284C7),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: _isUploading
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                    onPressed: () => _handleSendText(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(ChatMessage msg, String currentUserId) {
    final isMe = msg.senderId != 'vet-ai-consultant';
    final timeFormat = DateFormat('hh:mm a').format(msg.timestamp);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFF0284C7) : const Color(0xFF1E293B).withValues(alpha: 0.90),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 18),
          ),
          border: Border.all(
            color: isMe ? const Color(0xFF0284C7) : Colors.white.withValues(alpha: 0.12),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isMe ? Icons.person : Icons.support_agent_rounded,
                  size: 14,
                  color: isMe ? Colors.white70 : const Color(0xFF06B6D4),
                ),
                const SizedBox(width: 4),
                Text(
                  isMe ? 'Farmer' : 'Vet Consultant',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isMe ? Colors.white70 : const Color(0xFF06B6D4),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (msg.imageUrl != null && msg.imageUrl!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: msg.imageUrl!.startsWith('local:')
                      ? Image.file(File(msg.imageUrl!.replaceFirst('local:', '')), height: 160, width: double.infinity, fit: BoxFit.cover)
                      : CachedNetworkImage(
                          imageUrl: msg.imageUrl!,
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(color: Colors.grey.shade900, child: const Center(child: CircularProgressIndicator())),
                        ),
                ),
              ),
            Text(
              msg.content ?? '',
              style: GoogleFonts.poppins(
                fontSize: 13.5,
                color: Colors.white,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                timeFormat,
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: Colors.white60,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
