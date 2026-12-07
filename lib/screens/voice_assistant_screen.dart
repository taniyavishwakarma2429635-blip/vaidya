import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../services/gemini_service.dart';

enum _VoiceState { idle, listening, thinking, speaking }

class _Msg {
  final String role; // 'user' or 'model'
  String text;
  _Msg(this.role, this.text);
}

/// Voice assistant powered by Gemini: speak (Hindi / English) -> Gemini
/// answers (anything, no topic limit) -> answer is spoken back.
class VoiceAssistantScreen extends StatefulWidget {
  const VoiceAssistantScreen({super.key});

  @override
  State<VoiceAssistantScreen> createState() => _VoiceAssistantScreenState();
}

class _VoiceAssistantScreenState extends State<VoiceAssistantScreen> {
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final ScrollController _scroll = ScrollController();

  final List<_Msg> _messages = [];
  _VoiceState _state = _VoiceState.idle;
  bool _sttReady = false;
  bool _hindi = true; // which language the mic listens for
  String _liveText = '';
  String? _error;

  // Streaming + speaking queue (speak sentence by sentence, as they arrive)
  final List<String> _speakQueue = [];
  bool _ttsBusy = false; // a sentence is being spoken right now
  bool _streamDone = true; // Gemini finished sending the reply
  bool _cancelled = false; // user tapped stop
  String? _ttsLang; // last language set on the TTS engine
  // A finished sentence: text up to . ! ? or Hindi purna viram, then a space.
  static final RegExp _sentenceEnd = RegExp(r'^([\s\S]*?[.!?\u0964\n])\s');

  @override
  void initState() {
    super.initState();
    _initVoice();
  }

  Future<void> _initVoice() async {
    _sttReady = await _stt.initialize(
      onError: (e) {
        if (!mounted) return;
        if (e.errorMsg == 'error_no_match' ||
            e.errorMsg == 'error_speech_timeout') {
          setState(() => _state = _VoiceState.idle);
        } else {
          setState(() {
            _error = 'Mic error: ${e.errorMsg}';
            _state = _VoiceState.idle;
          });
        }
      },
    );
    await _tts.setSpeechRate(0.5);
    await _tts.setPitch(1.0);
    _tts.setCompletionHandler(_speakNext);
    _tts.setCancelHandler(() {
      _ttsBusy = false;
    });
    _tts.setErrorHandler((_) => _speakNext());
    if (!_sttReady && mounted) {
      setState(() => _error =
          'Microphone / speech recognition is not available. Please allow mic permission.');
    }
  }

  // ── Mic button ────────────────────────────────────────────────────────
  Future<void> _onMicTap() async {
    setState(() => _error = null);

    if (_state == _VoiceState.speaking || _state == _VoiceState.thinking) {
      await _stopEverything();
      return;
    }

    if (_state == _VoiceState.listening) {
      await _stt.stop();
      return;
    }

    if (!_sttReady) {
      await _initVoice();
      if (!_sttReady) return;
    }

    setState(() {
      _state = _VoiceState.listening;
      _liveText = '';
    });

    await _stt.listen(
      localeId: _hindi ? 'hi_IN' : 'en_IN',
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(milliseconds: 1800),
      onResult: (r) {
        if (!mounted) return;
        setState(() => _liveText = r.recognizedWords);
        if (r.finalResult) {
          final text = r.recognizedWords.trim();
          if (text.isEmpty) {
            setState(() => _state = _VoiceState.idle);
          } else {
            _askGemini(text);
          }
        }
      },
    );
  }

  // ── Gemini (streaming) ────────────────────────────────────────────────
  Future<void> _askGemini(String question) async {
    if (_state == _VoiceState.thinking) return;

    final history = _messages
        .reversed
        .take(6)
        .toList()
        .reversed
        .map((m) => {'role': m.role, 'text': m.text})
        .toList();

    final reply = _Msg('model', '');
    setState(() {
      _messages.add(_Msg('user', question));
      _liveText = '';
      _state = _VoiceState.thinking;
    });
    _scrollDown();

    _cancelled = false;
    _streamDone = false;
    _speakQueue.clear();
    var buffer = '';
    var added = false;

    try {
      await for (final chunk in GeminiService.sendMessageStream(
        userMessage: question,
        conversationHistory: history,
        systemPrompt: GeminiService.voicePrompt,
      )) {
        if (!mounted || _cancelled) return;
        buffer += chunk;
        reply.text += chunk;
        if (!added) {
          added = true;
          setState(() => _messages.add(reply));
        } else {
          setState(() {});
        }
        _scrollDown();

        // Speak every finished sentence right away.
        var m = _sentenceEnd.firstMatch(buffer);
        while (m != null) {
          _enqueue(m.group(1)!);
          buffer = buffer.substring(m.end);
          m = _sentenceEnd.firstMatch(buffer);
        }
        if (buffer.length > 220) {
          // very long sentence without punctuation: speak it anyway
          _enqueue(buffer);
          buffer = '';
        }
      }

      if (!mounted || _cancelled) return;
      if (buffer.trim().isNotEmpty) _enqueue(buffer);
      if (!added) {
        throw GeminiException(
            'Couldn\'t generate a response. Please try again.');
      }
      _streamDone = true;
      // If everything was already spoken, go back to idle.
      if (!_ttsBusy && _speakQueue.isEmpty && mounted) {
        setState(() => _state = _VoiceState.idle);
      }
    } on GeminiException catch (e) {
      _streamDone = true;
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _state = _VoiceState.idle;
      });
    } catch (_) {
      _streamDone = true;
      if (!mounted) return;
      setState(() {
        _error = 'Something went wrong. Please try again.';
        _state = _VoiceState.idle;
      });
    }
  }

  // ── Text to speech (sentence queue) ───────────────────────────────────
  void _enqueue(String sentence) {
    final clean = sentence.replaceAll(RegExp(r'[*#_`>]'), ' ').trim();
    if (clean.isEmpty) return;
    _speakQueue.add(clean);
    if (!_ttsBusy) _speakNext();
  }

  Future<void> _speakNext() async {
    if (_cancelled || !mounted) {
      _ttsBusy = false;
      return;
    }
    if (_speakQueue.isEmpty) {
      _ttsBusy = false;
      if (_streamDone && mounted) setState(() => _state = _VoiceState.idle);
      return;
    }
    _ttsBusy = true;
    final text = _speakQueue.removeAt(0);
    final lang =
        RegExp(r'[\u0900-\u097F]').hasMatch(text) ? 'hi-IN' : 'en-IN';
    if (_ttsLang != lang) {
      await _tts.setLanguage(lang);
      _ttsLang = lang;
    }
    if (!mounted || _cancelled) return;
    if (_state != _VoiceState.speaking) {
      setState(() => _state = _VoiceState.speaking);
    }
    await _tts.speak(text);
  }

  Future<void> _stopEverything() async {
    _cancelled = true;
    _streamDone = true;
    _speakQueue.clear();
    _ttsBusy = false;
    await _tts.stop();
    if (mounted) setState(() => _state = _VoiceState.idle);
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  @override
  void dispose() {
    _cancelled = true;
    _stt.cancel();
    _tts.stop();
    _scroll.dispose();
    super.dispose();
  }

  // ── UI ────────────────────────────────────────────────────────────────
  String get _statusText {
    switch (_state) {
      case _VoiceState.listening:
        return _hindi ? 'सुन रही हूँ... बोलिए' : 'Listening... speak now';
      case _VoiceState.thinking:
        return _hindi ? 'सोच रही हूँ...' : 'Thinking...';
      case _VoiceState.speaking:
        return _hindi
            ? 'बोल रही हूँ (रोकने के लिए टैप करें)'
            : 'Speaking (tap to stop)';
      case _VoiceState.idle:
        return _hindi
            ? 'माइक दबाकर कुछ भी पूछिए'
            : 'Tap the mic and ask anything';
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _state == _VoiceState.listening;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F7),
      appBar: AppBar(
        title: const Text('AI Voice Assistant'),
        backgroundColor: const Color(0xFF004D40),
        foregroundColor: Colors.white,
        actions: [
          if (_messages.isNotEmpty)
            IconButton(
              tooltip: 'New chat',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                await _stopEverything();
                setState(() {
                  _messages.clear();
                  _liveText = '';
                  _error = null;
                  _state = _VoiceState.idle;
                });
              },
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('हिन्दी')),
                  ButtonSegment(value: false, label: Text('English')),
                ],
                selected: {_hindi},
                onSelectionChanged: _state == _VoiceState.idle
                    ? (s) => setState(() => _hindi = s.first)
                    : null,
              ),
            ),
            Expanded(
              child: _messages.isEmpty && _liveText.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          _hindi
                              ? 'आप कुछ भी पूछ सकते हैं:\n"एक छोटी कहानी सुनाओ"\n"फोटोसिंथेसिस क्या होता है"\n"योगा के आसान टिप्स बताओ"'
                              : 'You can ask anything:\n"Tell me a short story"\n"Explain photosynthesis"\n"Give me easy yoga tips"',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.black54, fontSize: 15, height: 1.6),
                        ),
                      ),
                    )
                  : ListView(
                      controller: _scroll,
                      padding: const EdgeInsets.all(16),
                      children: [
                        ..._messages.map(_bubble),
                        if (_liveText.isNotEmpty)
                          _bubble(_Msg('user', _liveText), faded: true),
                      ],
                    ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(_error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red, fontSize: 13)),
              ),
            const SizedBox(height: 8),
            Text(_statusText,
                style: const TextStyle(color: Colors.black54, fontSize: 13)),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _onMicTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: active ? 88 : 76,
                height: active ? 88 : 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active ? Colors.red : const Color(0xFF004D40),
                  boxShadow: [
                    BoxShadow(
                      color: (active ? Colors.red : const Color(0xFF004D40))
                          .withOpacity(0.35),
                      blurRadius: active ? 24 : 12,
                      spreadRadius: active ? 6 : 1,
                    ),
                  ],
                ),
                child: _state == _VoiceState.thinking
                    ? const Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 3),
                      )
                    : Icon(
                        _state == _VoiceState.speaking
                            ? Icons.stop_rounded
                            : Icons.mic,
                        color: Colors.white,
                        size: 36),
              ),
            ),
            const SizedBox(height: 10),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'AI can make mistakes. For health problems, please see a doctor.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black45, fontSize: 11),
              ),
            ),
            const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }

  Widget _bubble(_Msg m, {bool faded = false}) {
    final isUser = m.role == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        decoration: BoxDecoration(
          color: isUser
              ? const Color(0xFF004D40).withOpacity(faded ? 0.5 : 1)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isUser
              ? null
              : [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 6)],
        ),
        child: Text(
          m.text,
          style: TextStyle(
              color: isUser ? Colors.white : Colors.black87,
              fontSize: 15,
              height: 1.4),
        ),
      ),
    );
  }
}