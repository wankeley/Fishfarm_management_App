import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../database/database_helper.dart';
import '../../models/chat_message_model.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/chat_repository.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';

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

  final List<String> _quickPrompts = const [
    'Water pH drop treatment',
    'Optimal feed ratio guide',
    'High ammonia prevention',
    'Fish gasping for oxygen',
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
    final userId = authProvider.currentUser?.id ?? DatabaseHelper.demoFarmerId;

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
      debugPrint('Error loading chat messages: $e');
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
        senderId: DatabaseHelper.demoVetId,
        content:
            'Hello! I am ${DatabaseHelper.demoVetName}, your aquaculture veterinary specialist.\nAsk me about water quality, feed ratios, or attach a fish photo for review.',
        timestamp: DateTime.now(),
      ),
    ];
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSendText([String? predefinedText]) async {
    final text = predefinedText ?? _textController.text.trim();
    if (text.isEmpty && _selectedImageFile == null) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final senderId = authProvider.currentUser?.id ?? DatabaseHelper.demoFarmerId;

    if (predefinedText == null) {
      _textController.clear();
    }

    setState(() => _isUploading = true);

    try {
      if (_selectedImageFile != null) {
        await _chatRepository.sendImageMessage(
          senderId,
          _selectedImageFile!,
          caption: text,
        );
      } else {
        await _chatRepository.sendTextMessage(senderId, text);
      }
      await _loadMessages();
    } catch (e) {
      debugPrint('Error sending message: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not send message: $e'),
            backgroundColor: AppColors.accentDanger,
          ),
        );
      }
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
      final pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1200,
      );

      if (pickedFile != null && mounted) {
        setState(() => _selectedImageFile = File(pickedFile.path));
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId =
        Provider.of<AuthProvider>(context, listen: false).currentUser?.id ??
            DatabaseHelper.demoFarmerId;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          GlassCard(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            borderRadius: 20,
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.accentCyan.withValues(alpha: 0.18),
                  child: const Icon(Icons.support_agent_rounded, color: AppColors.accentCyan),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DatabaseHelper.demoVetName,
                        style: GoogleFonts.poppins(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.accentEmerald,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Aquaculture Vet • SQLite Demo Consultation',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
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

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.accentCyan))
                : ListView.builder(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) => _buildChatBubble(_messages[index], currentUserId),
                  ),
          ),

          // Quick prompt chips
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _quickPrompts.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ActionChip(
                  backgroundColor: AppColors.surfaceElevated,
                  side: BorderSide(color: AppColors.accentCyan.withValues(alpha: 0.35)),
                  label: Text(
                    _quickPrompts[index],
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accentCyan,
                    ),
                  ),
                  onPressed: () => _handleSendText(_quickPrompts[index]),
                ),
              ),
            ),
          ),

          if (_selectedImageFile != null)
            GlassCard(
              margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              padding: const EdgeInsets.all(8),
              borderRadius: 16,
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      _selectedImageFile!,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Photo attached for vet review',
                      style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.cancel_rounded, color: AppColors.accentDanger),
                    onPressed: () => setState(() => _selectedImageFile = null),
                  ),
                ],
              ),
            ),

          SafeArea(
            top: false,
            child: GlassCard(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              borderRadius: 24,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.photo_camera_rounded, color: AppColors.accentCyan),
                    onPressed: () => _handlePickImage(ImageSource.camera),
                  ),
                  IconButton(
                    icon: const Icon(Icons.image_outlined, color: AppColors.accentCyan),
                    onPressed: () => _handlePickImage(ImageSource.gallery),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      style: GoogleFonts.poppins(fontSize: 13.5, color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: 'Ask vet or describe symptoms...',
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 6),
                      ),
                      onSubmitted: (_) => _handleSendText(),
                    ),
                  ),
                  Container(
                    decoration: const BoxDecoration(
                      color: AppColors.accentBlue,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: _isUploading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_rounded, color: Colors.white, size: 19),
                      onPressed: _isUploading ? null : () => _handleSendText(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(ChatMessage msg, String currentUserId) {
    final isMe = msg.senderId == currentUserId;
    final timeFormat = DateFormat('hh:mm a').format(msg.timestamp);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: isMe ? AppColors.accentBlue : AppColors.surfaceElevated,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 18),
          ),
          border: Border.all(
            color: isMe ? AppColors.accentSky.withValues(alpha: 0.45) : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isMe ? Icons.person_rounded : Icons.support_agent_rounded,
                  size: 13,
                  color: isMe ? Colors.white70 : AppColors.accentCyan,
                ),
                const SizedBox(width: 5),
                Text(
                  isMe ? 'You' : '${DatabaseHelper.demoVetName} • Vet',
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isMe ? Colors.white70 : AppColors.accentCyan,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (msg.imageUrl != null && msg.imageUrl!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: msg.imageUrl!.startsWith('local:')
                      ? Image.file(
                          File(msg.imageUrl!.replaceFirst('local:', '')),
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox(
                            height: 90,
                            child: Center(
                              child: Icon(Icons.broken_image_rounded, color: AppColors.textMuted),
                            ),
                          ),
                        )
                      : CachedNetworkImage(
                          imageUrl: msg.imageUrl!,
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => const SizedBox(
                            height: 120,
                            child: Center(child: CircularProgressIndicator()),
                          ),
                          errorWidget: (_, __, ___) => const SizedBox(
                            height: 90,
                            child: Center(
                              child: Icon(Icons.broken_image_rounded, color: AppColors.textMuted),
                            ),
                          ),
                        ),
                ),
              ),
            Text(
              msg.content ?? '',
              style: GoogleFonts.poppins(fontSize: 13.5, color: Colors.white, height: 1.4),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                timeFormat,
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: isMe ? Colors.white70 : AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
