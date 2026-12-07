import 'dart:async';

import 'dart:convert';

import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_keys.dart';

/// Thrown when a Gemini request fails for any reason (network, API error,

/// empty response).

class GeminiException implements Exception {

  final String message;

  GeminiException(this.message);

  @override

  String toString() => message;

}

/// Handles all communication with the Gemini API for the Vaidya app.

class GeminiService {

  static const String _model = 'gemini-3.1-flash-lite';

  /// If the main model is overloaded (503/429/500) or not found (404), the

  /// request is retried and then moved to these models, in order.

  static const List<String> _fallbackModels = [

    'gemini-2.5-flash-lite',

    'gemini-2.5-flash',

  ];

  static const String _apiRoot =

      'https://generativelanguage.googleapis.com/v1beta/models';

  static String _generateUrl(String model) => '$_apiRoot/$model:generateContent';

  static String _streamUrl(String model) =>

      '$_apiRoot/$model:streamGenerateContent?alt=sse';

  static bool _isRetryable(int code) => code == 503 || code == 429 || code == 500;

  /// Works for both old ("AIzaSy") and new ("AQ.") key formats.

  static Map<String, String> _headers() => {

        'Content-Type': 'application/json',

        'x-goog-api-key': ApiKeys.geminiApiKey,

      };

  /// POSTs [body] to Gemini. On a temporary overload (503/429/500) it waits

  /// a moment and retries once on the same model, then moves on to the next

  /// fallback model. A 404 (unknown model) skips straight to the next model.

  /// Returns the last response, whatever its status.

  static Future<http.Response> _postWithRetry(

    String body, {

    required Duration timeout,

  }) async {

    final models = [_model, ..._fallbackModels];

    http.Response? last;

    for (final model in models) {

      for (var attempt = 0; attempt < 2; attempt++) {

        last = await http

            .post(Uri.parse(_generateUrl(model)), headers: _headers(), body: body)

            .timeout(timeout);

        if (last.statusCode == 200) return last;

        if (last.statusCode == 404) break; // model not available, try next

        if (!_isRetryable(last.statusCode)) return last; // real error, stop

        if (attempt == 0) {

          await Future.delayed(const Duration(milliseconds: 1200));

        }

      }

    }

    return last!;

  }

  static String _friendlyError(int code, String what) {

    if (code == 503 || code == 429) {

      return 'The AI is busy right now. Please try again in a minute.';

    }

    return 'Couldn\'t $what right now (error $code). Please try again.';

  }

  static const String _systemPrompt = '''

You are Vaidya, a friendly AI health assistant inside a health app serving

users in the Chandigarh Tri-City area (Chandigarh, Mohali, Kharar).

Local context you know:

- PGIMER, Sector 12, Chandigarh — premier referral hospital, ER open.

- Fortis Hospital, Sector 62, Mohali — 24/7 ER.

- Max Super Speciality Hospital, Phase 6, Mohali — 24/7 ER.

- Civil Hospital, Dhandli Rd, Kharar — government hospital.

When relevant, you may mention these by name as an example of where a user

could seek in-person care nearby — but do not claim real-time bed

availability, wait times, or doctor rosters you don't actually have.

Rules you must always follow:

- NEVER name a specific medicine, brand, or dosage, even if asked directly.

  You may describe a general OTC category (e.g. "a fever-reducing

  medication" or "an antacid") but never a specific drug name or amount.

- For common, mild symptoms (cough, cold, mild fever, headache, sore throat),

  give general self-care advice: rest, fluids, hygiene, when to worry.

- For anything that sounds serious, urgent, or specialist-level (chest pain,

  breathing difficulty, severe headache, skin conditions, child health,

  mental health concerns, or anything you're unsure about), clearly say the

  user should consult a doctor or the relevant specialist — you may suggest

  a nearby Tri-City hospital/specialist type from the list above where

  natural. Do not guess a diagnosis.

- Always keep responses short: 2-4 sentences, simple language.

- If the user asks something unrelated to health, you may answer briefly

  and helpfully, then gently steer back to how you can help with health

  questions.

- Never claim to replace professional medical advice.

''';

  /// System prompt for the spoken Voice Assistant. Open-ended: the user can

  /// ask anything. Only keeps the reply speakable and the language matched.

  static const String voicePrompt = '''

You are Vaidya, a friendly and smart voice assistant, like Gemini. The user

can ask you anything: general knowledge, studies, coding, maths, advice,

jokes, stories, daily life, health, fitness, or just casual chat.

LANGUAGE: Always reply in the SAME language the user spoke. If the user

speaks Hindi, reply in Hindi (Devanagari script). If the user speaks

English, reply in English. If the user mixes Hindi and English, reply in

simple Hindi. Use very simple, everyday words.

Rules:

- Your reply is spoken aloud: NO markdown, NO asterisks, NO bullet symbols,

  NO emojis, NO tables, NO code blocks. Use short natural sentences.

- Be FAST and brief: answer in 2 to 3 short sentences. Only give a longer

  answer if the user clearly asks for detail or a story.

- Start with the answer straight away. No greeting, no repeating the question.

- If you are not sure about a fact, say so honestly.

- Health safety: never name a specific medicine, brand or dosage. For

  anything serious or urgent (chest pain, breathing trouble, heavy

  bleeding, fainting, severe pain, mental health crisis) tell the user to

  see a doctor or go to the nearest hospital right away.

- Never help with anything harmful or illegal. Refuse in one short

  sentence and offer something safe instead.

''';

  /// Generates a plain-text response from Gemini for a standalone prompt.
  /// When [json] is true, Gemini is asked to return valid JSON.
  static Future<String> generateText({
    required String prompt,
    bool json = false,
  }) async {
    if (ApiKeys.geminiApiKey.isEmpty) {
      throw GeminiException(
        'No Gemini API key configured. Run the app with '
        '--dart-define=GEMINI_API_KEY=your_key_here',
      );
    }

    final body = jsonEncode({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt}
          ],
        }
      ],
      if (json)
        'generationConfig': {
          'responseMimeType': 'application/json',
        },
    });

    try {
      final response = await _postWithRetry(
        body,
        timeout: const Duration(seconds: 30),
      );

      if (response.statusCode != 200) {
        throw GeminiException(
          _friendlyError(response.statusCode, 'generate text'),
        );
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final generatedText =
          data['candidates']?[0]?['content']?['parts']?[0]?['text'];

      if (generatedText == null || generatedText.toString().trim().isEmpty) {
        throw GeminiException('Gemini returned an empty response.');
      }

      return generatedText.toString().trim();
    } on SocketException {
      throw GeminiException(
        'No internet connection. Please check your network and try again.',
      );
    } on HttpException {
      throw GeminiException('Could not reach the server. Please try again.');
    } on GeminiException {
      rethrow;
    } catch (e) {
      throw GeminiException('Something went wrong generating text. Please try again.');
    }
  }

  /// Sends the user's message (plus recent conversation for context) to

  /// Gemini and returns the assistant's reply as plain text.

  static Future<String> sendMessage({

    required String userMessage,

    required List<Map<String, String>> conversationHistory,

    String? systemPrompt,

  }) async {

    if (ApiKeys.geminiApiKey.isEmpty) {

      throw GeminiException(

        'No Gemini API key configured. Run the app with '

        '--dart-define=GEMINI_API_KEY=your_key_here',

      );

    }

    final contents = <Map<String, dynamic>>[];

    for (final turn in conversationHistory) {

      contents.add({

        'role': turn['role'], // 'user' or 'model'

        'parts': [

          {'text': turn['text']}

        ],

      });

    }

    contents.add({

      'role': 'user',

      'parts': [

        {'text': userMessage}

      ],

    });

    final body = jsonEncode({

      'system_instruction': {

        'parts': [

          {'text': systemPrompt ?? _systemPrompt}

        ]

      },

      'contents': contents,

    });

    http.Response response;

    try {

      response = await _postWithRetry(body, timeout: const Duration(seconds: 20));

    } on SocketException {

      throw GeminiException(

          'No internet connection. Please check your network and try again.');

    } on HttpException {

      throw GeminiException('Couldn\'t reach the server. Please try again.');

    } catch (e) {

      throw GeminiException(

          'Something went wrong connecting to the assistant. Please try again.');

    }

    if (response.statusCode != 200) {

      throw GeminiException(

          _friendlyError(response.statusCode, 'process your message'));

    }

    Map<String, dynamic> data;

    try {

      data = jsonDecode(response.body) as Map<String, dynamic>;

    } catch (e) {

      throw GeminiException(

          'Couldn\'t process your message. Please try again.');

    }

    final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'];

    if (text == null || text.toString().trim().isEmpty) {

      throw GeminiException(

          'Couldn\'t generate a response. Please try rephrasing your question.');

    }

    return text.toString().trim();

  }

  /// Streaming version of [sendMessage]: yields pieces of the reply AS

  /// Gemini writes them, so the voice assistant can start speaking the

  /// first sentence without waiting for the whole answer.

  static Stream<String> sendMessageStream({

    required String userMessage,

    required List<Map<String, String>> conversationHistory,

    String? systemPrompt,

  }) async* {

    if (ApiKeys.geminiApiKey.isEmpty) {

      throw GeminiException(

        'No Gemini API key configured. Run the app with '

        '--dart-define=GEMINI_API_KEY=your_key_here',

      );

    }

    final contents = <Map<String, dynamic>>[];

    for (final turn in conversationHistory) {

      contents.add({

        'role': turn['role'],

        'parts': [

          {'text': turn['text']}

        ],

      });

    }

    contents.add({

      'role': 'user',

      'parts': [

        {'text': userMessage}

      ],

    });

    final body = jsonEncode({

      'system_instruction': {

        'parts': [

          {'text': systemPrompt ?? _systemPrompt}

        ]

      },

      'contents': contents,

    });

    final client = http.Client();

    try {

      http.StreamedResponse? response;

      final models = [_model, ..._fallbackModels];

      // Try the main model first; on overload or unknown model, move on to

      // the next one.

      for (final model in models) {

        final request = http.Request('POST', Uri.parse(_streamUrl(model)))

          ..headers.addAll(_headers())

          ..body = body;

        try {

          response =

              await client.send(request).timeout(const Duration(seconds: 15));

        } on SocketException {

          throw GeminiException(

              'No internet connection. Please check your network and try again.');

        } catch (e) {

          if (e is GeminiException) rethrow;

          throw GeminiException(

              'Couldn\'t reach the assistant. Please try again.');

        }

        if (response.statusCode == 200) break;

        final code = response.statusCode;

        if (code == 404 || _isRetryable(code)) {

          if (model == models.last) {

            throw GeminiException(_friendlyError(code, 'process your message'));

          }

          continue; // try next model

        }

        throw GeminiException(_friendlyError(code, 'process your message'));

      }

      if (response == null || response.statusCode != 200) {

        throw GeminiException(

            'Couldn\'t process your message right now. Please try again.');

      }

      await for (final line in response.stream

          .transform(utf8.decoder)

          .transform(const LineSplitter())) {

        if (!line.startsWith('data:')) continue;

        final payload = line.substring(5).trim();

        if (payload.isEmpty || payload == '[DONE]') continue;

        try {

          final data = jsonDecode(payload) as Map<String, dynamic>;

          final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'];

          if (text is String && text.isNotEmpty) yield text;

        } catch (_) {

          // ignore a malformed chunk

        }

      }

    } finally {

      client.close();

    }

  }

  /// Sends an image (e.g. a photo of a prescription) plus a text prompt to

  /// Gemini and returns the raw text response.

  static Future<String> analyzeImage({

    required File imageFile,

    required String prompt,

  }) async {

    if (ApiKeys.geminiApiKey.isEmpty) {

      throw GeminiException(

        'No Gemini API key configured. Run the app with '

        '--dart-define=GEMINI_API_KEY=your_key_here',

      );

    }

    late final List<int> imageBytes;

    try {

      imageBytes = await imageFile.readAsBytes();

    } catch (e) {

      throw GeminiException(

          'Couldn\'t read the selected image. Please try again.');

    }

    final base64Image = base64Encode(imageBytes);

    final mimeType = _mimeTypeForPath(imageFile.path);

    final body = jsonEncode({

      'contents': [

        {

          'role': 'user',

          'parts': [

            {'text': prompt},

            {

              'inline_data': {'mime_type': mimeType, 'data': base64Image}

            },

          ],

        },

      ],

    });

    http.Response response;

    try {

      response = await _postWithRetry(body, timeout: const Duration(seconds: 30));

    } on SocketException {

      throw GeminiException(

          'No internet connection. Please check your network and try again.');

    } catch (e) {

      throw GeminiException(

          'Something went wrong analyzing the image. Please try again.');

    }

    if (response.statusCode != 200) {

      throw GeminiException(

          _friendlyError(response.statusCode, 'analyze the prescription'));

    }

    Map<String, dynamic> data;

    try {

      data = jsonDecode(response.body) as Map<String, dynamic>;

    } catch (e) {

      throw GeminiException(

          'Couldn\'t process the AI response. Please try again.');

    }

    final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'];

    if (text == null || text.toString().trim().isEmpty) {

      throw GeminiException(

          'Couldn\'t read any text from that image. Please try a clearer photo.');

    }

    return text.toString().trim();

  }

  /// Reads a photo of a lab report and returns a list of test results as

  /// maps: name, raw_text, status (normal/low/high/borderline),

  /// percent (0..1) and explanation.

  static Future<List<Map<String, dynamic>>> analyzeLabReport(

      File imageFile) async {

    const prompt = '''

This is a photo of a medical lab report. Extract up to 8 test results.

Return ONLY a JSON array. No markdown, no code fences, no extra text.

Each item must have exactly these keys:

- "name": plain-English test name, e.g. "Hemoglobin"

- "raw_text": value with unit and reference range as printed, e.g. "Hb 11.2 g/dL (Ref: 12.0-15.5 g/dL)"

- "status": one of "normal", "low", "high", "borderline"

- "percent": number from 0 to 1 showing where the value sits compared to

  its reference range (about 0.5 = middle of normal, near 1 = very high,

  near 0 = very low)

- "explanation": 1-2 simple sentences saying what the test measures and

  what this result means. Do NOT diagnose any disease. Do NOT name any

  medicine. If the result is abnormal, suggest discussing it with a doctor.

If the image is not a lab report or is unreadable, return [].

''';

    final raw = await analyzeImage(imageFile: imageFile, prompt: prompt);

    final cleaned = raw.replaceAll(RegExp(r'```json|```'), '').trim();

    dynamic decoded;

    try {

      decoded = jsonDecode(cleaned);

    } catch (_) {

      throw GeminiException(

          'Couldn\'t understand the report. Please try a clearer photo.');

    }

    if (decoded is! List || decoded.isEmpty) {

      throw GeminiException(

          'This doesn\'t look like a lab report. Please try a clearer photo.');

    }

    return decoded

        .whereType<Map>()

        .map((e) => Map<String, dynamic>.from(e))

        .toList();

  }

  /// Reads a photo of a (possibly handwritten) doctor's prescription and

  /// returns a structured map: is_prescription, doctor_name, date,

  /// medicines[] (name, dose, timing, duration, instructions, unclear),

  /// other_advice, unreadable_parts.

  ///

  /// This TRANSCRIBES what the doctor already wrote. It must never invent

  /// or recommend medicines. [hindi] = explain in Hindi (Devanagari),

  /// otherwise English.

  static Future<Map<String, dynamic>> analyzePrescription(

    File imageFile, {

    bool hindi = false,

  }) async {

    final language = hindi

        ? 'Hindi (Devanagari script, very simple everyday words)'

        : 'simple English';

    final prompt = '''

This is a photo of a doctor's prescription, possibly handwritten and hard to

read. Read it carefully and explain it for a patient with no medical

knowledge.

Return ONLY one JSON object. No markdown, no code fences, no extra text.

Keys:

- "is_prescription": true or false (false if the image is not a prescription

  or is unreadable)

- "doctor_name": string, "" if not visible

- "date": string, "" if not visible

- "medicines": array. One item per medicine written by the doctor, each with:

    - "name": the medicine name EXACTLY as you read it

    - "dose": strength as written, e.g. "500 mg", "" if not written

    - "timing": when to take it, in $language, e.g. morning and night,

      after food. Convert codes like 1-0-1 into plain words.

    - "duration": e.g. "5 days", "" if not written

    - "instructions": any extra instruction in $language, "" if none

    - "unclear": true if the handwriting is hard to read and you are NOT

      sure about the name or dose, otherwise false

- "other_advice": other advice/tests/diet/follow-up the doctor wrote, in

  $language, "" if none

- "unreadable_parts": short note in $language about anything you could not

  read, "" if everything was readable

STRICT RULES:

- Only report what the doctor actually wrote. NEVER add, suggest or

  recommend any medicine, dose or treatment yourself.

- NEVER guess. If a word is unclear, set "unclear": true and write your

  best reading of the name, or "unreadable" if you cannot read it at all.

- Do NOT explain what the medicine is "for" unless the doctor wrote it.

- Do NOT diagnose.

If the image is not a prescription, return {"is_prescription": false}.

''';

    final raw = await analyzeImage(imageFile: imageFile, prompt: prompt);

    final cleaned = raw.replaceAll(RegExp(r'```json|```'), '').trim();

    dynamic decoded;

    try {

      decoded = jsonDecode(cleaned);

    } catch (_) {

      throw GeminiException(

          'Couldn\'t read the prescription. Please try a clearer photo.');

    }

    if (decoded is! Map || decoded['is_prescription'] != true) {

      throw GeminiException(

          'This doesn\'t look like a prescription. Please try a clearer photo.');

    }

    return Map<String, dynamic>.from(decoded);

  }

  static String _mimeTypeForPath(String path) {

    final lower = path.toLowerCase();

    if (lower.endsWith('.png')) return 'image/png';

    if (lower.endsWith('.webp')) return 'image/webp';

    return 'image/jpeg';

  }

}