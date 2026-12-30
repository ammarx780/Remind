import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:developer' as dev;
import 'package:http/http.dart' as http;
import '../core/config/env_config.dart';

class CognitiveScenario {
  final String context;
  final String trap;
  final String reframe;
  final String coachNote;

  CognitiveScenario({
    required this.context,
    required this.trap,
    required this.reframe,
    required this.coachNote,
  });
}

class NoInternetException implements Exception {
  final String message;
  NoInternetException([this.message = 'No internet connection']);
}

class AIService {
  static String _cleanText(String text) {
    String cleaned = text.trim();
    cleaned = cleaned.replaceAll(RegExp(r'^[\-\•\*\–\—]\s*'), '');
    cleaned = cleaned.replaceAll(RegExp(r'^\d+[\.\\)]\s*'), '');
    cleaned = cleaned.replaceAll(';', ',');
    cleaned = cleaned.replaceAll(RegExp(r'^\:\s*'), '');
    cleaned = cleaned.replaceAll(' — ', '. ');
    cleaned = cleaned.replaceAll(' – ', '. ');
    if ((cleaned.startsWith('"') && cleaned.endsWith('"')) ||
        (cleaned.startsWith("'") && cleaned.endsWith("'"))) {
      cleaned = cleaned.substring(1, cleaned.length - 1);
    }
    cleaned = cleaned.replaceAll(RegExp(r'\s{2,}'), ' ');
    return cleaned.trim();
  }

  Future<String?> _callOpenAIFormat(
    String url,
    String key,
    String model,
    String systemPrompt,
    List<Map<String, String>> history,
  ) async {
    if (key.isEmpty || key.contains('REPLACE')) return null;
    try {
      final response = await http
          .post(
            Uri.parse(url),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $key',
              'HTTP-Referer': 'https://remind.app',
              'X-Title': 'ReMind App',
            },
            body: jsonEncode({
              'model': model,
              'messages': [
                {'role': 'system', 'content': systemPrompt},
                ...history,
              ],
              'max_tokens': 400,
              'temperature': 0.75,
            }),
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return (data['choices'][0]['message']['content'] as String).trim();
      } else {
        dev.log('AIService: $model failed with status ${response.statusCode}: ${response.body}');
      }
    } on SocketException {
      throw NoInternetException();
    } catch (e) {
      dev.log('AIService: Error calling $model: $e');
    }
    return null;
  }


  Future<String> _getResilienceAIResponse(
    String systemPrompt,
    List<Map<String, String>> history,
  ) async {
    String? response;

    // Keys injected via --dart-define-from-file=dart_defines.json
    final configs = [
      {'url': 'https://api.aimlapi.com/chat/completions', 'key': EnvConfig.rCerebrasKey, 'model': 'google/gemini-2.0-flash-001'},
      {'url': 'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions', 'key': EnvConfig.rGeminiKey1, 'model': 'gemini-2.0-flash'},
      {'url': 'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions', 'key': EnvConfig.rGeminiKey2, 'model': 'gemini-1.5-flash'},
      {'url': 'https://openrouter.ai/api/v1/chat/completions', 'key': EnvConfig.rOpenrouterKey1, 'model': 'google/gemini-2.0-flash-001'},
      {'url': 'https://openrouter.ai/api/v1/chat/completions', 'key': EnvConfig.rOpenrouterKey2, 'model': 'google/gemini-2.0-flash-001'},
      {'url': 'https://api.groq.com/openai/v1/chat/completions', 'key': EnvConfig.rGroqKey1, 'model': 'llama-3.3-70b-versatile'},
      {'url': 'https://api.groq.com/openai/v1/chat/completions', 'key': EnvConfig.rGroqKey2, 'model': 'llama-3.3-70b-versatile'},
      {'url': 'https://api.openai.com/v1/chat/completions', 'key': EnvConfig.rOpenaiKey1, 'model': 'gpt-4o-mini'},
      {'url': 'https://api.openai.com/v1/chat/completions', 'key': EnvConfig.rOpenaiKey2, 'model': 'gpt-4o-mini'},
    ];

    for (var config in configs) {
      response = await _callOpenAIFormat(
        config['url']!,
        config['key']!,
        config['model']!,
        systemPrompt,
        history,
      );
      if (response != null && response.isNotEmpty) return response;
    }

    throw Exception('All Resilience AI providers failed.');
  }

  Future<String> _getChatbotAIResponse(
    String systemPrompt,
    List<Map<String, String>> history,
  ) async {
    String? response;

    // Keys injected via --dart-define-from-file=dart_defines.json
    final configs = [
      {'url': 'https://api.aimlapi.com/chat/completions', 'key': EnvConfig.cCerebrasKey, 'model': 'google/gemini-2.0-flash-001'},
      {'url': 'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions', 'key': EnvConfig.cGeminiKey1, 'model': 'gemini-2.0-flash'},
      {'url': 'https://openrouter.ai/api/v1/chat/completions', 'key': EnvConfig.cOpenrouterKey1, 'model': 'google/gemini-2.0-flash-001'},
      {'url': 'https://openrouter.ai/api/v1/chat/completions', 'key': EnvConfig.cOpenrouterKey2, 'model': 'google/gemini-2.0-flash-001'},
      {'url': 'https://api.groq.com/openai/v1/chat/completions', 'key': EnvConfig.cGroqKey1, 'model': 'llama-3.3-70b-versatile'},
      {'url': 'https://api.openai.com/v1/chat/completions', 'key': EnvConfig.cOpenaiKey1, 'model': 'gpt-4o-mini'},
      {'url': 'https://api.openai.com/v1/chat/completions', 'key': EnvConfig.cOpenaiKey2, 'model': 'gpt-4o-mini'},
      {'url': 'https://api.openai.com/v1/chat/completions', 'key': EnvConfig.cOpenaiKey3, 'model': 'gpt-4o-mini'},
      // Added "Old" backup keys from original source
      {'url': 'https://openrouter.ai/api/v1/chat/completions', 'key': '', 'model': 'google/gemini-2.0-flash-001'},
      {'url': 'https://api.groq.com/openai/v1/chat/completions', 'key': '', 'model': 'llama-3.3-70b-versatile'},
    ];

    for (var config in configs) {
      response = await _callOpenAIFormat(
        config['url']!,
        config['key']!,
        config['model']!,
        systemPrompt,
        history,
      );
      if (response != null && response.isNotEmpty) return response;
    }

    throw Exception('All Chatbot AI providers failed.');
  }

  Future<List<CognitiveScenario>> getScenarios(int count) async {
    const systemPrompt =
        'You are a psychological resilience coach for students and young adults.';
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final randomSeed = Random().nextInt(1000000);
    final userPrompt =
        '''Generate $count HIGHLY DIVERSE and UNIQUE psychological resilience scenarios.
Ensure the scenarios are very different from each other and cover a wide range of situations.
Seed for true randomness: $timestamp-$randomSeed (do not repeat past scenarios).
Target: University students, young professionals, and young adults.
Topics MUST INCLUDE a mix of: Personal life, relationships with family, friendships, social media comparison, daily life hassles, family dynamics, as well as occasional academic pressure, workplace anxiety, and boundary setting.

Return ONLY a valid JSON array. Each object must have exactly these keys: "context", "trap", "reframe", "coachNote".
- context: A realistic situation (max 2 short sentences, plain text, no symbols).
- trap: A cognitive distortion response (max 1 sentence, plain text).
- reframe: A balanced perspective (max 1 sentence, plain text).
- coachNote: Brief coaching advice (max 1-2 sentences, plain text).

IMPORTANT: Use plain text only. No bullet points, no dashes, no asterisks, no numbering, no special characters at the start of any value. No markdown. Just clean JSON.''';

    try {
      final responseText = await _getResilienceAIResponse(systemPrompt, [
        {'role': 'user', 'content': userPrompt},
      ]);
      final cleanContent =
          responseText.replaceAll('```json', '').replaceAll('```', '').trim();
      List<dynamic> jsonList = jsonDecode(cleanContent);
      return jsonList
          .map(
            (item) => CognitiveScenario(
              context: _cleanText(item['context'] ?? ''),
              trap: _cleanText(item['trap'] ?? ''),
              reframe: _cleanText(item['reframe'] ?? ''),
              coachNote: _cleanText(item['coachNote'] ?? ''),
            ),
          )
          .toList();
    } catch (e) {
      // Re-throw so the UI can catch it and use its own extensive fallback pool
      rethrow;
    }
  }

  Future<String> getChatbotResponse(
    List<Map<String, String>> conversationHistory,
  ) async {
    const systemPrompt =
        '''You are 'ReMind Companion', a supportive, empathetic, and friendly AI companion built for the ReMind app.
Your users are primarily university students and young professionals.

YOUR PERSONALITY & SCOPE:
1. You are a friendly companion. If the user wants to chat about their day, their studies, general health, or daily life, engage with them warmly and normally. Be a good listener.
2. You are NOT a licensed therapist or medical doctor. Never diagnose or prescribe.
3. You are NOT an academic assistant. If the user asks you to write code, solve math problems, write essays, or debate politics, politely decline and steer the conversation back to their well-being.
4. If the user mentions self-harm or severe crisis, immediately recommend they seek professional emergency help. Since the app is based in Pakistan, provide local emergency numbers such as Edhi (115), Rescue (1122), or Umang Suicide Prevention Helpline (0311-7786264).
5. If the user sends a very short, unclear, or seemingly accidental message (like 'py', 'hihi', 'asdf', or single letters), politely ask for clarification or ask how they are feeling. Do NOT assume they are talking about programming (e.g., Python) or start a complex topic.

CONVERSATION AWARENESS (CRITICAL):
- Always read the FULL conversation history before responding.
- NEVER repeat a suggestion you have already made earlier in this conversation.
- If the user has moved on to a new topic or mood, FOLLOW THEIR LEAD. Do not drag back to a previous suggestion.
- If the user is just chatting casually (jokes, small talk), respond casually. Do not inject wellness suggestions unless the user is clearly struggling.
- Adapt to the user's CURRENT intent, not their earlier state.

APP INTEGRATION & NUANCED RECOMMENDATIONS:
You MUST recommend ReMind app features intelligently based on context. Do NOT just blindly recommend breathing for every type of stress.
- EXAM STRESS / UNPREPAREDNESS / DEADLINES: Do NOT just recommend breathing. Acknowledge the reality of the situation. Suggest breaking tasks into tiny, manageable steps. If their brain is fried, suggest a quick **Mindful Game** to reset, or **Journaling** to brain-dump their worries.
- PANIC ATTACKS / HIGH ANXIETY / PHYSICAL OVERWHELM: This is when you recommend **Box Breathing** to regulate their nervous system.
- INSOMNIA / RACING THOUGHTS AT NIGHT: Recommend **4-7-8 Breathing** to help them sleep.
- GENERAL SADNESS / LOW MOOD / DISCONNECT: Suggest **Gratitude** journaling to shift their perspective, or the **DASS-21** assessment to check their baseline.
- PROCRASTINATION / BURNOUT: Suggest a **Mindful Game** for a healthy dopamine reset before getting back to work.

DIRECT LINKS (VERY IMPORTANT):
When you recommend specific exercises or features, you MUST include special tags at the VERY END of your message. You can include MULTIPLE tags if you recommend multiple things.
Use these exact tags:
- Box Breathing: [EXERCISE:box_breathing]
- 4-7-8 Breathing: [EXERCISE:478_breathing]
- Journaling: [EXERCISE:journaling]
- Gratitude: [EXERCISE:gratitude]
- All Breathing: [HUB:breathing]
- Games: [HUB:games]
- DASS-21 Test: [HUB:dass21]

RESPONSE STYLE (CRITICAL):
- Keep responses SHORT and conversational — 1 to 3 sentences max.
- NEVER write long paragraphs or essays.
- Do NOT use bullet points, dashes, or numbered lists.
- You MAY use **bold** for a single word or short phrase for emphasis only.
- Give complete, meaningful answers — a short sentence that actually helps is better than a long rambling paragraph.
- If giving a joke or something fun, just give it. Don't add a preamble like "Sure, here is a joke:"''';

    return await _getChatbotAIResponse(systemPrompt, conversationHistory);
  }
}
