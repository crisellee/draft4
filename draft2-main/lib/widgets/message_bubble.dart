import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/chat_message.dart';

class MessageBubble extends StatefulWidget {
  final ChatMessage message;
  final Color? bubbleColor;

  const MessageBubble({Key? key, required this.message, this.bubbleColor}) : super(key: key);

  @override
  _MessageBubbleState createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  final FlutterTts _flutterTts = FlutterTts();
  bool _isPlaying = false;
  bool _wasCopied = false;

  @override
  void initState() {
    super.initState();
    _flutterTts.setCompletionHandler(() {
      if (mounted) {
        setState(() {
          _isPlaying = false;
        });
      }
    });
  }

  Color _getTextColor(Color backgroundColor) {
    return backgroundColor.computeLuminance() > 0.5 ? Colors.black : Colors.white;
  }

  void _speak() async {
    if (widget.message.text.isNotEmpty) {
      setState(() {
        _isPlaying = true;
      });
      await _flutterTts.setLanguage("fil-PH");
      await _flutterTts.speak(widget.message.text);
    }
  }

  void _stop() async {
    await _flutterTts.stop();
    setState(() {
      _isPlaying = false;
    });
  }

  void _copyToClipboard() {
    Clipboard.setData(ClipboardData(text: widget.message.text)).then((_) {
      setState(() {
        _wasCopied = true;
      });
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _wasCopied = false;
          });
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final bubbleColor = widget.message.role == 'user'
        ? Colors.blue[300]!
        : widget.bubbleColor ?? Colors.green[100]!;
    final textColor = _getTextColor(bubbleColor);

    return Align(
      alignment: widget.message.role == 'user'
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.message.imageData != null)
              Image.memory(
                base64Decode(widget.message.imageData!),
                height: 200,
                width: 200,
                fit: BoxFit.cover,
              ),
            if (widget.message.text.isNotEmpty)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(widget.message.text, style: TextStyle(fontSize: 16, color: textColor)),
                  ),
                  if (widget.message.role != 'user')
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(_isPlaying ? Icons.stop : Icons.volume_up, color: textColor),
                          onPressed: _isPlaying ? _stop : _speak,
                        ),
                        IconButton(
                          icon: Icon(_wasCopied ? Icons.check : Icons.copy, color: textColor),
                          onPressed: _copyToClipboard,
                        ),
                      ],
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }
}
