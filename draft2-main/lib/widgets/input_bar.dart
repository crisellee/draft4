import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';

class InputBar extends StatefulWidget {
  final Function(String, String?) onSendMessage;

  const InputBar({Key? key, required this.onSendMessage}) : super(key: key);

  @override
  State<InputBar> createState() => _InputBarState();
}

class _InputBarState extends State<InputBar> {
  final TextEditingController _textController = TextEditingController();
  final SpeechToText _speechToText = SpeechToText();
  bool _isListening = false;
  bool _canSend = false;
  Uint8List? _selectedImageData;

  @override
  void initState() {
    super.initState();
    _speechToText.initialize();
    _textController.addListener(() {
      setState(() {
        _canSend = _textController.text.trim().isNotEmpty || _selectedImageData != null;
      });
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _speechToText.stop();
    super.dispose();
  }

  void _sendMessage() {
    final text = _textController.text.trim();
    String? imageBase64;
    if (_selectedImageData != null) {
      imageBase64 = base64Encode(_selectedImageData!);
    }

    if (text.isNotEmpty || imageBase64 != null) {
      widget.onSendMessage(text, imageBase64);
      _textController.clear();
      setState(() {
        _selectedImageData = null;
      });
    }
  }

  void _listen() async {
    if (!_isListening) {
      bool available = await _speechToText.initialize();
      if (available) {
        setState(() => _isListening = true);
        _speechToText.listen(
          onResult: (val) => setState(() {
            _textController.text = val.recognizedWords;
          }),
        );
      }
    } else {
      setState(() => _isListening = false);
      _speechToText.stop();
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final imageData = await pickedFile.readAsBytes();
      setState(() {
        _selectedImageData = imageData;
        _canSend = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        children: [
          if (_selectedImageData != null)
            Stack(
              children: [
                Image.memory(
                  _selectedImageData!,
                  height: 100,
                  width: 100,
                  fit: BoxFit.cover,
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      setState(() {
                        _selectedImageData = null;
                        _canSend = _textController.text.trim().isNotEmpty;
                      });
                    },
                  ),
                ),
              ],
            ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.image),
                onPressed: _pickImage,
              ),
              Expanded(
                child: TextField(
                  controller: _textController,
                  decoration: InputDecoration(
                    hintText: 'Type your Message...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onSubmitted: (value) => _sendMessage(),
                ),
              ),
              IconButton(
                icon: Icon(_isListening ? Icons.mic_off : Icons.mic),
                onPressed: _listen,
              ),
              const SizedBox(width: 8),
              FloatingActionButton(
                onPressed: _canSend ? _sendMessage : null,
                mini: true,
                backgroundColor: _canSend ? Colors.blue : Colors.grey,
                elevation: _canSend ? 6 : 0,
                child: const Icon(Icons.send),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
