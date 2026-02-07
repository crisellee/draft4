import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../models/chat_message.dart';
import '../services/gemini_service.dart';
import '../services/chat_service.dart';
import '../widgets/input_bar.dart';
import '../widgets/message_bubble.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:flutter/foundation.dart'; // kIsWeb

class ChatScreen extends StatefulWidget {
  final String persona;
  final Color? bubbleColor;

  const ChatScreen({super.key, required this.persona, this.bubbleColor});

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatService _chatService = ChatService();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;
  late Color? _currentBubbleColor;

  @override
  void initState() {
    super.initState();
    _currentBubbleColor = widget.bubbleColor;
    _sendGreetingIfEmpty();
  }

  Future<void> _exportChat() async {
    final history = await _chatService.getChatHistory(widget.persona).first;
    final chatContent = history
        .where((msg) => msg.text != 'GENERATE_GREETING')
        .map((msg) => '${msg.role == 'user' ? 'You' : 'AI'}: ${msg.text}')
        .join('\n');

    if (kIsWeb) {
      await Share.share(chatContent, subject: 'Chat with ${widget.persona}');
    } else {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/chat_with_${widget.persona}.txt');
      await file.writeAsString(chatContent);
      await Share.share(chatContent, subject: 'Chat with ${widget.persona}');
    }
  }

  void _showColorPicker() {
    Color pickerColor = _currentBubbleColor ?? Colors.green[100]!;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pick a color!'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: pickerColor,
            onColorChanged: (color) => pickerColor = color,
            showLabel: true,
            pickerAreaHeightPercent: 0.8,
          ),
        ),
        actions: <Widget>[
          ElevatedButton(
            child: const Text('Got it'),
            onPressed: () {
              setState(() => _currentBubbleColor = pickerColor);
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _clearConversation() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Clear Conversation'),
          content: const Text('Are you sure you want to delete this conversation?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Clear'),
            ),
          ],
        );
      },
    );

    if (shouldClear == true) {
      await _chatService.clearChat(widget.persona);
      _sendGreetingIfEmpty();
    }
  }

  Future<void> _sendGreetingIfEmpty() async {
    final history = await _chatService.getChatHistory(widget.persona).first;
    if (history.isEmpty) {
      setState(() => _isLoading = true);
      try {
        final trigger = ChatMessage(
          text: 'GENERATE_GREETING',
          role: 'user',
          timestamp: DateTime.now(),
        );
        await _chatService.saveMessage(trigger, widget.persona);

        final updatedHistory = await _chatService.getChatHistory(widget.persona).first;

        final greeting = await GeminiService.sendMultiTurnMessage(
          updatedHistory,
          persona: widget.persona,
        );

        final aiMessage = ChatMessage(
          text: greeting,
          role: 'model',
          timestamp: DateTime.now(),
        );
        await _chatService.saveMessage(aiMessage, widget.persona);
      } catch (e) {
        addLocalError('Failed to generate greeting: $e');
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  void addLocalError(String message) {
    _chatService.saveMessage(
      ChatMessage(
        text: '❌ Error: $message',
        role: 'model',
        timestamp: DateTime.now(),
      ),
      widget.persona,
    );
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

  Future<void> handleSend(String text, String? imageBase64) async {
    final userMessage = ChatMessage(
      text: text,
      role: 'user',
      timestamp: DateTime.now(),
      imageData: imageBase64,
    );
    await _chatService.saveMessage(userMessage, widget.persona);

    setState(() => _isLoading = true);

    try {
      final history = await _chatService.getChatHistory(widget.persona).first;

      final aiResponse = await GeminiService.sendMultiTurnMessage(
        history,
        persona: widget.persona,
      );

      final aiMessage = ChatMessage(
        text: aiResponse,
        role: 'model',
        timestamp: DateTime.now(),
      );
      await _chatService.saveMessage(aiMessage, widget.persona);
    } catch (e) {
      addLocalError('$e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.persona),
        backgroundColor: Colors.teal[600],
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'share') {
                _exportChat();
              } else if (value == 'color') {
                _showColorPicker();
              } else if (value == 'clear') {
                _clearConversation();
              }
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              const PopupMenuItem<String>(
                value: 'share',
                child: Text('Share Conversation'),
              ),
              const PopupMenuItem<String>(
                value: 'color',
                child: Text('Set Bubble Color'),
              ),
              const PopupMenuItem<String>(
                value: 'clear',
                child: Text('Clear Conversation'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _chatService.getChatHistory(widget.persona),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data ?? [];
                final displayMessages = messages.where((msg) => msg.text != 'GENERATE_GREETING').toList();

                WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

                if (displayMessages.isEmpty) {
                  return const Center(child: Text('Start the conversation!'));
                }

                return ListView.builder(
                  controller: _scrollController,
                  itemCount: displayMessages.length,
                  itemBuilder: (context, index) {
                    return MessageBubble(message: displayMessages[index], bubbleColor: _currentBubbleColor);
                  },
                );
              },
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(strokeWidth: 2),
                  SizedBox(width: 12),
                  Text('Thinking...'),
                ],
              ),
            ),
          InputBar(onSendMessage: handleSend),
        ],
      ),
    );
  }
}
