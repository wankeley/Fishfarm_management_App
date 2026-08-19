enum MessageType { text, image }

class ChatMessage {
  final String? id;
  final String senderId;
  final String? receiverId;
  final String? content;
  final String? imageUrl;
  final MessageType messageType;
  final DateTime timestamp;

  ChatMessage({
    this.id,
    required this.senderId,
    this.receiverId,
    this.content,
    this.imageUrl,
    this.messageType = MessageType.text,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  bool get isImage => messageType == MessageType.image || (imageUrl != null && imageUrl!.isNotEmpty);

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'sender_id': senderId,
      'receiver_id': receiverId,
      'content': content,
      'image_url': imageUrl,
      'message_type': messageType.name,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    final typeStr = map['message_type'] ?? 'text';
    final type = typeStr == 'image' ? MessageType.image : MessageType.text;

    return ChatMessage(
      id: map['id']?.toString(),
      senderId: map['sender_id']?.toString() ?? '',
      receiverId: map['receiver_id']?.toString(),
      content: map['content'],
      imageUrl: map['image_url'],
      messageType: map['image_url'] != null && (map['image_url'] as String).isNotEmpty ? MessageType.image : type,
      timestamp: map['timestamp'] != null ? DateTime.parse(map['timestamp']) : DateTime.now(),
    );
  }
}
