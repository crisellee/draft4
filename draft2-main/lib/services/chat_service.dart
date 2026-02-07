import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:chat_ui_v2/models/chat_message.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => FirebaseAuth.instance.currentUser;

  Stream<List<ChatMessage>> getChatHistory(String persona) {
    final user = currentUser;
    if (user == null) {
      return Stream.value([]);
    }
    return _firestore
        .collection('chats')
        .doc(user.uid)
        .collection(persona)
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => ChatMessage.fromFirestore(doc)).toList();
    });
  }

  Future<void> saveMessage(ChatMessage message, String persona) async {
    final user = currentUser;
    if (user == null) return;

    await _firestore
        .collection('chats')
        .doc(user.uid)
        .collection(persona)
        .add(message.toFirestore());
  }

  Future<void> clearChat(String persona) async {
    final user = currentUser;
    if (user == null) return;

    final snapshot = await _firestore
        .collection('chats')
        .doc(user.uid)
        .collection(persona)
        .get();

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
