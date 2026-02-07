import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  final String text;
  final String role;
  final DateTime timestamp;
  final String? imageUrl; // For compatibility or future use with URLs
  final String? imageData; // For base64 image data

  ChatMessage({
    required this.text,
    required this.role,
    required this.timestamp,
    this.imageUrl,
    this.imageData,
  });

  factory ChatMessage.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return ChatMessage(
      text: data['text'] as String? ?? '',
      role: data['role'] as String? ?? 'user',
      timestamp: (data['timestamp'] as Timestamp? ?? Timestamp.now()).toDate(),
      imageUrl: data['imageUrl'] as String?,
      imageData: data['imageData'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'text': text,
      'role': role,
      'timestamp': FieldValue.serverTimestamp(),
      'imageUrl': imageUrl,
      'imageData': imageData,
    };
  }
}
