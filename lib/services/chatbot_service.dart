import 'dart:convert';
import 'package:http/http.dart' as http;

class ChatbotService {
  static const String _apiKey = 'api-key';
  static const String _baseUrl = 'https://api.openai.com/v1';

  static final List<Map<String, String>> _conversationHistory = [];

  static Future<String> sendMessage(String message) async {
    try {
      // Add user message to conversation history
      _conversationHistory.add({'role': 'user', 'content': message});

      // Create system message for agriculture context
      final systemMessage = {
        'role': 'system',
        'content': '''You are KrishiKarya AI Assistant, an expert agricultural chatbot for Indian farmers. You provide helpful advice on:
- Crop selection and cultivation techniques
- Soil management and fertilization
- Pest control and disease management
- Irrigation and water management
- Modern farming equipment and technology
- Government schemes and subsidies for Indian farmers
- Market prices and agricultural trends
- Sustainable and organic farming practices

Always provide practical, region-specific advice for Indian agriculture. Be concise but thorough. If you don't know something, admit it and suggest consulting local agricultural experts.'''
      };

      // Prepare messages for API call (keep last 10 messages to manage context)
      final messages = <Map<String, String>>[
        systemMessage,
        ..._conversationHistory.length > 10 
            ? _conversationHistory.sublist(_conversationHistory.length - 10)
            : _conversationHistory
      ];

      final response = await http.post(
        Uri.parse('$_baseUrl/chat/completions'),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'gpt-3.5-turbo',
          'messages': messages,
          'max_tokens': 500,
          'temperature': 0.7,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final assistantMessage = data['choices'][0]['message']['content'];
        
        // Add assistant response to conversation history
        _conversationHistory.add({'role': 'assistant', 'content': assistantMessage});
        
        return assistantMessage;
      } else {
        print('OpenAI API Error: ${response.statusCode} - ${response.body}');
        throw Exception('Failed to get response from OpenAI');
      }
    } catch (e) {
      print('Chatbot error: $e');
      return 'Sorry, I encountered an error. Please try again later.\n\nYou can ask me about:\n• Crop selection and cultivation\n• Soil management\n• Pest control\n• Irrigation techniques\n• Government schemes\n• Market prices';
    }
  }

  static void clearConversation() {
    _conversationHistory.clear();
  }

  static List<Map<String, String>> getConversationHistory() {
    return List.from(_conversationHistory);
  }
}
