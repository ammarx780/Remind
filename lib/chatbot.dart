import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter/services.dart';
import 'package:ionicons/ionicons.dart';
import 'core/theme/app_theme.dart';
import 'core/services/chat_storage_service.dart';
import 'services/ai_service.dart';
import 'exercise_screen.dart';
import 'core/models/exercise_config.dart';
import 'activities/games_hub_screen.dart';
import 'activities/breathing_hub_screen.dart';
import 'activities/dass21_screen.dart';
import 'core/utils/dialog_utils.dart';
import 'core/models/chat_models.dart';
import 'core/services/user_stats_service.dart';
import 'package:intl/intl.dart';
import 'core/theme/screen_header.dart';
import 'core/theme/animated_gradient_bg.dart';

// ChatScreen is now integrated into the main navigation system.
// The standalone ReMindApp wrapper has been removed.

class ChatScreen extends StatefulWidget {
  final String? initialMessage;
  const ChatScreen({super.key, this.initialMessage});

  @override
  State<ChatScreen> createState() => ChatScreenState();
}

class ChatScreenState extends State<ChatScreen> {
  bool isTempChat = false;
  bool _isTyping = false;
  bool _userIsTyping = false; // tracks if user has started typing

  // Cache regex objects for performance
  static final RegExp _exerciseRegex = RegExp(r'\[EXERCISE:(.*?)\]');
  static final RegExp _hubRegex = RegExp(r'\[HUB:(.*?)\]');
  static final RegExp _boldRegex = RegExp(r'\*\*');
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final uuid = Uuid();
  final ChatStorageService _storageService = ChatStorageService();

  @override
  void initState() {
    super.initState();
    _loadHistory();
    UserStatsService.instance.addListener(_handleServiceState);
    _messageController.addListener(_onTextChanged);

    if (widget.initialMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _sendMessage(widget.initialMessage!);
      });
    }
  }

  void _onTextChanged() {
    final hasText = _messageController.text.isNotEmpty;
    if (hasText != _userIsTyping) {
      setState(() {
        _userIsTyping = hasText;
      });
    }
  }

  Future<void> _loadHistory() async {
    final history = await _storageService.getAllChats();
    if (mounted) {
      UserStatsService.instance.updateChatState(history: history);
    }
  }

  // Start new chat - always starts in current mode (default light)
  void startNewChat() {
    UserStatsService.instance.updateChatState(clearChatId: true, messages: []);
    _scrollToBottom();
  }

  // Load chat - restores the mode it was saved in
  void loadChat(ChatHistoryItem chat) {
    UserStatsService.instance.setChatPrivateMode(chat.isDarkMode);
    UserStatsService.instance.updateChatState(
      chatId: chat.id,
      messages: List.from(chat.messages),
    );
    _scrollToBottom();
  }

  Future<void> _sendMessage(String text) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty) {
      _messageController.clear();
      return;
    }

    final now = TimeOfDay.now();
    final timeString = "${now.hour}:${now.minute.toString().padLeft(2, '0')}";

    final messages = List<ChatMessage>.from(
      UserStatsService.instance.currentMessages,
    );
    messages.add(
      ChatMessage(
        id: uuid.v4(),
        text: trimmedText,
        isUser: true,
        time: timeString,
      ),
    );
    UserStatsService.instance.updateChatState(messages: messages);

    setState(() {
      _messageController.clear();
      _isTyping = true;
      _userIsTyping = false; // reset typing indicator when message is sent
    });

    _scrollToBottom();

    try {
      final allMessages = UserStatsService.instance.currentMessages;
      final recentMessages = allMessages.length > 12 
          ? allMessages.sublist(allMessages.length - 12) 
          : allMessages;

      final history = recentMessages
          .map(
            (m) => {
              'role': m.isUser ? 'user' : 'assistant',
              'content': m.text,
            },
          )
          .toList();

      final aiService = AIService();
      final responseText = await aiService.getChatbotResponse(history);

      if (mounted) {
        final respNow = TimeOfDay.now();
        final respTimeString =
            "${respNow.hour}:${respNow.minute.toString().padLeft(2, '0')}";

        final updatedMessages = List<ChatMessage>.from(
          UserStatsService.instance.currentMessages,
        );
        updatedMessages.add(
          ChatMessage(
            id: uuid.v4(),
            text: responseText,
            isUser: false,
            time: respTimeString,
          ),
        );
        UserStatsService.instance.updateChatState(messages: updatedMessages);

        setState(() {
          _isTyping = false;
        });
        _saveToHistoryIfNeeded();
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        String errorText =
            "I'm having trouble connecting right now. Please check your internet connection and try again.";

        if (e is! NoInternetException) {
          errorText =
              "I'm having a bit of a service hiccup. Please try again in a moment.";
        }

        final updatedMessages = List<ChatMessage>.from(
          UserStatsService.instance.currentMessages,
        );
        updatedMessages.add(
          ChatMessage(
            id: uuid.v4(),
            text: errorText,
            isUser: false,
            time: timeString,
          ),
        );
        UserStatsService.instance.updateChatState(messages: updatedMessages);

        setState(() {
          _isTyping = false;
        });
        _scrollToBottom();
      }
    }
  }

  // Save chat - captures current mode
  void _saveToHistoryIfNeeded() {
    final service = UserStatsService.instance;
    if (isTempChat) return;

    if (service.currentMessages.length < 2) return;

    if (service.currentChatId == null) {
      final firstUserMessage = service.currentMessages.firstWhere(
        (m) => m.isUser,
        orElse: () => service.currentMessages[0],
      );
      final title =
          firstUserMessage.text.length > 30
              ? '${firstUserMessage.text.substring(0, 30)}...'
              : firstUserMessage.text;

      final newChat = ChatHistoryItem(
        id: uuid.v4(),
        title: title,
        time: DateFormat('MMM d, h:mm a').format(DateTime.now()),
        isDarkMode: isTempChat,
        messages: List.from(service.currentMessages),
      );

      final updatedHistory = List<ChatHistoryItem>.from(service.chatHistory);
      updatedHistory.insert(0, newChat);
      service.updateChatState(history: updatedHistory, chatId: newChat.id);

      _storageService.saveChat(newChat);
    } else {
      final index = service.chatHistory.indexWhere(
        (c) => c.id == service.currentChatId,
      );
      if (index != -1) {
        final existingChat = service.chatHistory[index];
        final updatedChat = ChatHistoryItem(
          id: service.currentChatId!,
          title: existingChat.title,
          time: DateFormat('MMM d, h:mm a').format(DateTime.now()),
          isDarkMode: existingChat.isDarkMode,
          messages: List.from(service.currentMessages),
        );

        final updatedHistory = List<ChatHistoryItem>.from(service.chatHistory);
        updatedHistory[index] = updatedChat;
        service.updateChatState(history: updatedHistory);

        _storageService.saveChat(updatedChat);
      }
    }
  }

  void _onQuickReply(String reply) {
    _sendMessage(reply);
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    UserStatsService.instance.removeListener(_handleServiceState);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleServiceState() {
    if (mounted) {
      setState(() {
        isTempChat = UserStatsService.instance.isChatPrivateMode;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // ⚡ Use focused MediaQuery APIs so this build() is NOT triggered by
    // keyboard open/close (viewInsets changes). Only padding.top is read here.
    final double statusBarHeight = MediaQuery.paddingOf(context).top;

    final Color backgroundColor =
        isTempChat ? const Color(0xFF1A1C24) : AppTheme.background;
    final Color headerColor =
        isTempChat ? const Color(0xFF242731) : Colors.white;
    final Color textColor = isTempChat ? Colors.white : AppTheme.textPrimary;
    final Color subTextColor =
        isTempChat ? Colors.white70 : AppTheme.textSecondary;

    final bool hasMessages =
        UserStatsService.instance.currentMessages.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.transparent,
      // Setting resizeToAvoidBottomInset: false means the Scaffold does NOT
      // resize its body when the keyboard appears. Instead _ChatInputField
      // reads viewInsets itself and only IT rebuilds — everything above stays
      // pinned and raster-cached.
      resizeToAvoidBottomInset: false,
      body: AnimatedGradientBackground(
        child: Container(
          color: isTempChat ? backgroundColor : null,
          child: Column(
            children: [
          // Status bar spacer — reads only padding.top (not viewInsets)
          RepaintBoundary(
            child: Stack(
              children: [
                Container(
                  height: statusBarHeight,
                  color: isTempChat ? const Color(0xFF1A1C24) : Colors.transparent,
                ),
                SafeArea(
                  bottom: false,
                  child: _buildChatHeader(headerColor, textColor, subTextColor),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _buildWarningBanner(isTempChat),
          Expanded(
            child: RepaintBoundary(child: _buildChatArea()),
          ),
          // Quick replies: hide when chat has messages, user is typing, OR
          // keyboard is open (detected inside _ChatInputField via callback)
          if (!hasMessages && !_userIsTyping)
            _KeyboardHideable(
              child: _buildQuickReplies(isTempChat),
            ),
          // ⚡ Extracted to its own widget — only this rebuilds on keyboard events
          _ChatInputField(
            isTemp: isTempChat,
            backgroundColor: backgroundColor,
            borderColor: isTempChat
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.grey.withValues(alpha: 0.1),
            controller: _messageController,
            onSubmitted: _sendMessage,
          ),
        ],
      ),
    ),
    ),
    );
  }

  Widget _buildWarningBanner(bool isTemp) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isTemp ? Colors.black26 : Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            Ionicons.information_circle_outline,
            size: 18,
            color: isTemp ? Colors.white70 : AppTheme.primaryBlue,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isTemp
                  ? "Temporary chat - Messages won't be saved to history"
                  : "This is a support chatbot. For urgent help, contact a professional.",
              style: AppTheme.tiny12.copyWith(
                color: isTemp ? Colors.white70 : AppTheme.primaryBlue,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatArea() {
    final service = UserStatsService.instance;
    final messages = service.currentMessages;

    if (messages.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Ionicons.chatbubble_ellipses_outline,
                size: 64,
                color:
                    isTempChat
                        ? Colors.white.withValues(alpha: 0.1)
                        : const Color(0xFF9CB8D8),
              ),
              const SizedBox(height: 16),
              Text(
                "How are you feeling today?",
                style: AppTheme.heading24.copyWith(
                  fontSize: 18,
                  color: isTempChat ? Colors.white54 : AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isTempChat
                    ? "Temporary mode - Start chatting, nothing will be saved"
                    : "Start a conversation or use quick replies below",
                textAlign: TextAlign.center,
                style: AppTheme.body16.copyWith(
                  fontSize: 14,
                  color: isTempChat ? Colors.white38 : AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final subTextColor = isTempChat ? Colors.white70 : AppTheme.textSecondary;

    return RepaintBoundary(
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        itemCount: messages.length + (_isTyping ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == messages.length && _isTyping) {
            return Align(
              alignment: Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color:
                      isTempChat
                          ? const Color(0xFF2E3B4E)
                          : const Color(0xFFEEF2F6),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                    bottomLeft: Radius.circular(4),
                    bottomRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Typing...",
                      style: AppTheme.body16.copyWith(
                        color: subTextColor,
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final message = messages[index];
          final isUser = message.isUser;
          return Align(
            alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              decoration: BoxDecoration(
                color:
                    isUser
                        ? AppTheme.primaryBlue
                        : (isTempChat ? const Color(0xFF2E3B4E) : const Color(0xFFF5F8FC)),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isUser ? 20 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 20),
                ),
                border: !isUser && !isTempChat 
                  ? Border.all(color: const Color(0xFFE2E8F0), width: 1)
                  : null,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: !isUser && !isTempChat
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildMessageContent(
                        message.text,
                        isUser,
                        isTempChat,
                        subTextColor,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        message.time,
                        style: AppTheme.tiny12.copyWith(
                          color: subTextColor,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildMessageContent(
                        message.text,
                        isUser,
                        isTempChat,
                        subTextColor,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        message.time,
                        style: AppTheme.tiny12.copyWith(
                          color: isUser
                              ? Colors.white.withValues(alpha: 0.7)
                              : subTextColor,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuickReplies(bool isTemp) {
    final replies = [
      "I need motivation",
      "Tell me something positive",
      "I'm stressed",
      "Breathing exercise",
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children:
            replies.map((reply) {
              return InkWell(
                onTap: () => _onQuickReply(reply),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color:
                        isTemp
                            ? Colors.white.withValues(alpha: 0.05)
                            : const Color(0xFFF0F4FA),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color:
                          isTemp
                              ? Colors.white.withValues(alpha: 0.1)
                              : const Color(0xFFDDE5F0),
                    ),
                  ),
                  child: Text(
                    reply,
                    style: AppTheme.body16.copyWith(
                      fontSize: 13,
                      color: isTemp ? Colors.white70 : AppTheme.textPrimary,
                    ),
                  ),
                ),
              );
            }).toList(),
      ),
    );
  }


  Widget _buildChatHeader(Color bg, Color titleColor, Color subColor) {
    final bool isDark = isTempChat;
    final Color contentColor = Colors.white;
    final Color subContentColor =
        isDark ? Colors.white70 : Colors.white.withValues(alpha: 0.8);

    return ScreenHeader(
      imagePath: isDark ? null : 'assets/images/headers/chat_header.png',
      bottomRadius: isDark ? 0 : 28,
      overlayGradient:
          isDark
              ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF242731).withValues(alpha: 0.85),
                  const Color(0xFF1A1C23).withValues(alpha: 0.95),
                ],
              )
              : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 24, 12, 24),
        child: Row(
          children: [
            IconButton(
              icon: Icon(Ionicons.menu_outline, color: contentColor),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Chat",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: subContentColor,
                      letterSpacing: 1.1,
                    ),
                  ),
                  Text(
                    isTempChat
                        ? "Temporary Chat"
                        : (UserStatsService.instance.currentChatId == null
                            ? "New Chat"
                            : "ReMind Companion"),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: contentColor,
                      letterSpacing: -0.5,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isTempChat
                          ? "Privacy Mode Active"
                          : (UserStatsService.instance.currentChatId == null
                              ? "Start a conversation"
                              : "Always here to listen"),
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                isTempChat
                    ? Ionicons.chatbubble_outline
                    : Ionicons.shield_outline,
                color: Colors.white,
              ),
              onPressed: () {
                final targetMode = !isTempChat;
                if (UserStatsService.instance.currentMessages.isEmpty) {
                  setState(() {
                    isTempChat = targetMode;
                  });
                  UserStatsService.instance.setChatPrivateMode(targetMode);
                } else {
                  _showModeSwitchDialog(targetMode);
                }
              },
              tooltip: isTempChat ? "Regular Mode" : "Private Mode",
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageContent(
    String text,
    bool isUser,
    bool isDark,
    Color subTextColor,
  ) {
    final textColor =
        isUser ? Colors.white : (isDark ? Colors.white : AppTheme.textPrimary);

    final exerciseMatches = _exerciseRegex.allMatches(text);
    final hubMatches = _hubRegex.allMatches(text);

    String cleanText =
        text
            .replaceAll(RegExp(r'\[EXERCISE:.*?\]'), '')
            .replaceAll(RegExp(r'\[HUB:.*?\]'), '')
            .trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _renderRichText(cleanText, textColor),
        if (exerciseMatches.isNotEmpty || hubMatches.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...exerciseMatches.map(
                (m) => _buildExerciseLinkButton(m.group(1)!, isDark, false),
              ),
              ...hubMatches.map(
                (m) => _buildExerciseLinkButton(m.group(1)!, isDark, true),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _renderRichText(String text, Color baseColor) {
    if (!text.contains('**')) {
      return Text(
        text,
        style: AppTheme.body16.copyWith(
          color: baseColor,
          fontSize: 15,
          height: 1.5,
          fontFamily: 'Inter',
        ),
      );
    }

    final List<TextSpan> spans = [];
    final parts = text.split(_boldRegex);

    for (int i = 0; i < parts.length; i++) {
      if (i % 2 == 1) {
        spans.add(
          TextSpan(
            text: parts[i],
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        );
      } else {
        if (parts[i].isNotEmpty) {
          spans.add(TextSpan(text: parts[i]));
        }
      }
    }

    return RichText(
      text: TextSpan(
        style: AppTheme.body16.copyWith(
          color: baseColor,
          fontSize: 15,
          height: 1.5,
          fontFamily: 'Inter',
        ),
        children: spans,
      ),
    );
  }

  Widget _buildExerciseLinkButton(String type, bool isDark, bool isHub) {
    String label = "";
    IconData icon = Ionicons.flash_outline;
    VoidCallback? onTap;

    if (isHub) {
      switch (type) {
        case 'breathing':
          label = "Breathing Hub";
          icon = Ionicons.leaf_outline;
          onTap =
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BreathingHubScreen()),
              );
          break;
        case 'games':
          label = "Mindful Games";
          icon = Ionicons.game_controller_outline;
          onTap =
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const GamesHubScreen()),
              );
          break;
        case 'dass21':
          label = "Take DASS-21";
          icon = Ionicons.clipboard_outline;
          onTap =
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DASS21Screen()),
              );
          break;
        default:
          return const SizedBox.shrink();
      }
    } else {
      switch (type) {
        case 'box_breathing':
          label = "Box Breathing";
          icon = Ionicons.sync_outline;
          onTap =
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (_) => const ExerciseScreen(
                        config: ExerciseConfig.boxBreathing,
                      ),
                ),
              );
          break;
        case '478_breathing':
          label = "4-7-8 Breathing";
          icon = Ionicons.leaf_outline;
          onTap =
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (_) => const ExerciseScreen(
                        config: ExerciseConfig.breathing478,
                      ),
                ),
              );
          break;
        case 'journaling':
          label = "Open Journal";
          icon = Ionicons.book_outline;
          onTap =
              () => UserStatsService.instance.switchTab(2, action: 'journal');
          break;
        case 'gratitude':
          label = "Write Gratitude";
          icon = Ionicons.heart_outline;
          onTap =
              () => UserStatsService.instance.switchTab(2, action: 'gratitude');
          break;
        default:
          return const SizedBox.shrink();
      }
    }

    final btnColor =
        isDark
            ? Colors.white.withValues(alpha: 0.1)
            : AppTheme.primaryBlue.withValues(alpha: 0.1);
    final txtColor = isDark ? Colors.white : AppTheme.primaryBlue;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.mediumImpact();
          onTap?.call();
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: btnColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: txtColor.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: txtColor),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: txtColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Ionicons.chevron_forward,
                size: 14,
                color: txtColor.withValues(alpha: 0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showModeSwitchDialog(bool toTemp) {
    DialogUtils.showCustomDialog(
      context: context,
      title: toTemp ? "Switch to Private Mode?" : "Switch to Regular Mode?",
      message:
          toTemp
              ? "Messages won't be saved to history in Private Mode. Your current chat will be hidden."
              : "Messages will be saved to history. Your private chat session will end.",
      confirmLabel: "Switch",
      icon:
          toTemp
              ? Ionicons.shield_checkmark_outline
              : Ionicons.chatbubble_outline,
      iconColor: AppTheme.primaryBlue,
    ).then((confirmed) {
      if (confirmed == true && mounted) {
        UserStatsService.instance.updateChatState(
          clearChatId: true,
          messages: [],
        );
        UserStatsService.instance.setChatPrivateMode(toTemp);
      }
    });
  }
}

class ChatHistoryDrawer extends StatelessWidget {
  const ChatHistoryDrawer({super.key});

  void _confirmDelete(BuildContext context, ChatHistoryItem item) {
    DialogUtils.showCustomDialog(
      context: context,
      title: "Delete Conversation?",
      message:
          "Are you sure you want to delete '${item.title}'? This action cannot be undone.",
      confirmLabel: "Delete",
      confirmColor: Colors.redAccent,
      icon: Ionicons.trash_outline,
      iconColor: Colors.redAccent,
    ).then((confirmed) {
      if (confirmed == true) {
        UserStatsService.instance.deleteChatState(item.id);
        ChatStorageService().deleteChat(item.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = UserStatsService.instance;
    final isTempChat = service.isChatPrivateMode;
    final chatHistory = service.chatHistory;
    final currentChatId = service.currentChatId;

    return Drawer(
      backgroundColor: isTempChat ? const Color(0xFF1A1C24) : Colors.white,
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              decoration: BoxDecoration(
                color:
                    isTempChat
                        ? const Color(0xFF242731)
                        : AppTheme.primaryBlue.withValues(alpha: 0.05),
                border: Border(
                  bottom: BorderSide(
                    color:
                        isTempChat
                            ? Colors.white10
                            : Colors.grey.withValues(alpha: 0.1),
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Chat History",
                        style: AppTheme.heading24.copyWith(
                          fontSize: 20,
                          color:
                              isTempChat ? Colors.white : AppTheme.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Navigator.pop(context);
                          UserStatsService.instance.startNewChat();
                        },
                        icon: const Icon(
                          Ionicons.add_circle_outline,
                          color: AppTheme.primaryBlue,
                        ),
                        tooltip: "New Chat",
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "${chatHistory.length} conversations",
                    style: AppTheme.tiny12.copyWith(
                      color:
                          isTempChat ? Colors.white60 : AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child:
                chatHistory.isEmpty
                    ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Ionicons.chatbubble_outline,
                            size: 48,
                            color:
                                isTempChat ? Colors.white10 : Colors.grey[300],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "No history yet",
                            style: AppTheme.body16.copyWith(
                              color:
                                  isTempChat
                                      ? Colors.white30
                                      : AppTheme.textLight,
                            ),
                          ),
                        ],
                      ),
                    )
                    : ListView.builder(
                      padding: EdgeInsets.zero,
                      itemCount: chatHistory.length,
                      itemBuilder: (context, index) {
                        final item = chatHistory[index];
                        final isActive = item.id == currentChatId;
                        return Dismissible(
                          key: Key(item.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            color: Colors.redAccent.withValues(alpha: 0.1),
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            child: const Icon(
                              Ionicons.trash,
                              color: Colors.redAccent,
                            ),
                          ),
                          onDismissed: (_) => _confirmDelete(context, item),
                          child: ListTile(
                            selected: isActive,
                            selectedTileColor:
                                isTempChat
                                    ? Colors.white.withValues(alpha: 0.03)
                                    : AppTheme.primaryBlue.withValues(
                                      alpha: 0.05,
                                    ),
                            leading: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color:
                                    item.isDarkMode
                                        ? const Color(0xFF2E3B4E)
                                        : AppTheme.primaryBlue.withValues(
                                          alpha: 0.1,
                                        ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                isActive
                                    ? Ionicons.chatbubble
                                    : Ionicons.chatbubble_outline,
                                color:
                                    item.isDarkMode
                                        ? Colors.white
                                        : AppTheme.primaryBlue,
                                size: 16,
                              ),
                            ),
                            title: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.label16.copyWith(
                                fontSize: 14,
                                fontWeight:
                                    isActive
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                color:
                                    isTempChat
                                        ? Colors.white
                                        : AppTheme.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              item.time,
                              style: AppTheme.tiny12.copyWith(
                                color:
                                    isTempChat
                                        ? Colors.white38
                                        : AppTheme.textSecondary,
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Ionicons.trash_outline,
                                color: Colors.redAccent,
                                size: 18,
                              ),
                              onPressed: () => _confirmDelete(context, item),
                            ),
                            onTap: () {
                              Navigator.pop(context);
                              UserStatsService.instance.loadChat(item);
                            },
                          ),
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Keyboard optimization widgets
// ─────────────────────────────────────────────────────────────────────────────

class _KeyboardHideable extends StatelessWidget {
  final Widget child;
  const _KeyboardHideable({required this.child});

  @override
  Widget build(BuildContext context) {
    // Check raw view insets from the window/view to detect keyboard 
    // even if the parent Scaffold has consumed the MediaQuery insets.
    final rawBottomInset = View.of(context).viewInsets.bottom;
    if (rawBottomInset > 0) return const SizedBox.shrink();
    return child;
  }
}

class _ChatInputField extends StatelessWidget {
  final bool isTemp;
  final Color backgroundColor;
  final Color borderColor;
  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;

  const _ChatInputField({
    required this.isTemp,
    required this.backgroundColor,
    required this.borderColor,
    required this.controller,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final paddingBottom = MediaQuery.paddingOf(context).bottom;

    return Container(
      color: backgroundColor,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: _ChatInputFieldBody(
        isTemp: isTemp,
        controller: controller,
        onSubmitted: onSubmitted,
        borderColor: borderColor,
        paddingBottom: paddingBottom,
      ),
    );
  }
}

class _ChatInputFieldBody extends StatelessWidget {
  final bool isTemp;
  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;
  final Color borderColor;
  final double paddingBottom;

  const _ChatInputFieldBody({
    required this.isTemp,
    required this.controller,
    required this.onSubmitted,
    required this.borderColor,
    this.paddingBottom = 0,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + paddingBottom),
      decoration: BoxDecoration(
        color: isTemp ? const Color(0xFF242731) : Colors.white.withValues(alpha: 0.65),
        border: Border(top: BorderSide(color: borderColor)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxHeight: 120, // prevent unbounded growth from newlines
              ),
              child: Scrollbar(
                child: TextField(
                  controller: controller,
                  onSubmitted: onSubmitted,
                  maxLines: null, // grows naturally up to maxHeight
                  minLines: 1,
                  maxLength: 500,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  scrollPhysics: const BouncingScrollPhysics(),
                  decoration: InputDecoration(
                    counterText: "", // Hide the default counter for a cleaner look
                    hintText: "Type your message...",
                    hintStyle: AppTheme.body16.copyWith(
                      color:
                          isTemp
                              ? Colors.white.withValues(alpha: 0.3)
                              : AppTheme.textLight,
                      fontSize: 14,
                    ),
                    filled: true,
                    fillColor:
                        isTemp
                            ? Colors.white.withValues(alpha: 0.05)
                            : const Color(0xFFF8F9FB),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  style: AppTheme.body16.copyWith(
                    color: isTemp ? Colors.white : AppTheme.textPrimary,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            margin: const EdgeInsets.only(bottom: 4),
            decoration: BoxDecoration(
              color: AppTheme.primaryBlue,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryBlue.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(Ionicons.send, color: Colors.white, size: 18),
              onPressed: () => onSubmitted(controller.text),
            ),
          ),
        ],
      ),
        ),
      ),
    );
  }
}
