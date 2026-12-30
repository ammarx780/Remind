class ChatHistoryItem {
  final String id;
  final String title;
  final String time;
  final List<ChatMessage> messages;
  final bool isDarkMode;

  ChatHistoryItem({
    required this.id,
    required this.title,
    required this.time,
    required this.messages,
    required this.isDarkMode,
  });
}

class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final String time;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.time,
  });
}
