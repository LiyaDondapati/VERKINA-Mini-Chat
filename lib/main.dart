import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MiniChatApp());
}

// Message model
class ChatMessage {
  final String sender;
  final String english;
  final String telugu;
  final bool isMe;
  final DateTime time;
  bool showTelugu;

  ChatMessage({
    required this.sender,
    required this.english,
    required this.telugu,
    required this.isMe,
    required this.time,
    this.showTelugu = false,
  });
}

// Main application
class MiniChatApp extends StatelessWidget {
  const MiniChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Mini Chat',
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const ChatScreen(),
    );
  }
}

// Chat screen
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController messageController = TextEditingController();

  final ScrollController scrollController = ScrollController();

  bool isTranslating = false;

  final List<ChatMessage> messages = [
    ChatMessage(
      sender: 'Ravi',
      english: 'Good morning!',
      telugu: 'శుభోదయం!',
      isMe: false,
      time: DateTime.now(),
    ),
    ChatMessage(
      sender: 'Me',
      english: 'How are you?',
      telugu: 'మీరు ఎలా ఉన్నారు?',
      isMe: true,
      time: DateTime.now(),
    ),
    ChatMessage(
      sender: 'Ravi',
      english: 'I am fine, thank you.',
      telugu: 'నేను బాగున్నాను, ధన్యవాదాలు.',
      isMe: false,
      time: DateTime.now(),
    ),
    ChatMessage(
      sender: 'Ravi',
      english: 'Are you coming to the meeting?',
      telugu: 'మీరు సమావేశానికి వస్తున్నారా?',
      isMe: false,
      time: DateTime.now(),
    ),
    ChatMessage(
      sender: 'Me',
      english: 'Yes, I will be there at 10.',
      telugu: 'అవును, నేను 10 గంటలకు అక్కడ ఉంటాను.',
      isMe: true,
      time: DateTime.now(),
    ),
  ];

  // Translate English text into Telugu
  Future<String> translateToTelugu(String text) async {
    final uri = Uri.https('translate.googleapis.com', '/translate_a/single', {
      'client': 'gtx',
      'sl': 'en',
      'tl': 'te',
      'dt': 't',
      'q': text,
    });

    final response = await http.get(uri).timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Translation service unavailable');
    }

    final data = jsonDecode(response.body);

    final translatedText = (data[0] as List)
        .map((part) => part[0]?.toString() ?? '')
        .join();

    if (translatedText.trim().isEmpty) {
      throw Exception('Empty translation received');
    }

    return translatedText;
  }

  // Send a message
  Future<void> sendMessage() async {
    final text = messageController.text.trim();

    if (text.isEmpty || isTranslating) return;

    messageController.clear();

    setState(() {
      isTranslating = true;
    });

    String teluguText;
    bool translationFailed = false;

    try {
      teluguText = await translateToTelugu(text);
    } catch (e) {
      teluguText = text;
      translationFailed = true;
      debugPrint('Translation error: $e');
    }

    if (!mounted) return;

    setState(() {
      messages.add(
        ChatMessage(
          sender: 'Me',
          english: text,
          telugu: teluguText,
          isMe: true,
          time: DateTime.now(),
        ),
      );

      isTranslating = false;
    });

    if (translationFailed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Translation failed. Check your internet connection.'),
        ),
      );
    }

    // Scroll to newest message
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mini Chat'),
            Text('Ravi', style: TextStyle(fontSize: 12)),
          ],
        ),
        backgroundColor: Colors.teal.shade900,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.all(12),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                return MessageBubble(
                  message: messages[index],
                  onTranslate: () {
                    setState(() {
                      messages[index].showTelugu = !messages[index].showTelugu;
                    });
                  },
                );
              },
            ),
          ),

          if (isTranslating)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text('Translating message...'),
            ),

          MessageInput(
            controller: messageController,
            onSend: sendMessage,
            isTranslating: isTranslating,
          ),
        ],
      ),
    );
  }
}

// Individual chat bubble
class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback onTranslate;

  const MessageBubble({
    super.key,
    required this.message,
    required this.onTranslate,
  });

  @override
  Widget build(BuildContext context) {
    final alignment = message.isMe
        ? Alignment.centerRight
        : Alignment.centerLeft;

    final color = message.isMe ? Colors.teal.shade800 : Colors.grey.shade800;

    final displayText = message.showTelugu ? message.telugu : message.english;

    final time =
        '${message.time.hour.toString().padLeft(2, '0')}:'
        '${message.time.minute.toString().padLeft(2, '0')}';

    return Align(
      alignment: alignment,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.sender,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 6),
            Text(displayText, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  time,
                  style: const TextStyle(fontSize: 10, color: Colors.white60),
                ),
                const SizedBox(width: 12),
                TextButton(
                  onPressed: onTranslate,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 24),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    message.showTelugu ? 'English' : 'తెలుగు',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Message input section
class MessageInput extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final bool isTranslating;

  const MessageInput({
    super.key,
    required this.controller,
    required this.onSend,
    required this.isTranslating,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      color: Colors.grey.shade900,
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              enabled: !isTranslating,
              onSubmitted: (_) => onSend(),
              decoration: const InputDecoration(
                hintText: 'Type a message...',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: isTranslating ? null : onSend,
            icon: const Icon(Icons.send),
            color: Colors.white,
            style: IconButton.styleFrom(backgroundColor: Colors.teal),
          ),
        ],
      ),
    );
  }
}
