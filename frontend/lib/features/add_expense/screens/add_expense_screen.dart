import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../../core/theme/app_theme.dart';
import '../../../models/transaction.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../sms_sync/sms_sync_provider.dart';
import '../../sms_sync/sms_sync_screen.dart';
import '../providers/add_expense_provider.dart';
import '../voice/web_voice_recorder.dart';

const _categories = ['food', 'transport', 'shopping', 'entertainment', 'bills', 'health', 'education', 'other'];
const _paymentMethods = ['cash', 'upi', 'card', 'netbanking', 'other'];

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  // AI mode
  final _textController = TextEditingController();
  String? _selectedChip;
  final _quickCategories = ['Coffee', 'Groceries', 'Transit', 'Dinner', 'Shopping', 'Bills'];

  // Manual mode
  bool _manualMode = false;
  final _amountCtrl = TextEditingController();
  final _merchantCtrl = TextEditingController();
  String _selectedCategory = 'food';
  String _selectedPayment = 'cash';

  // Voice input. Mobile uses native on-device recognition (speech_to_text);
  // web records audio and transcribes it server-side via Whisper.
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechReady = false;
  bool _listening = false;
  String _textBeforeListen = '';

  final WebVoiceRecorder _recorder = WebVoiceRecorder();
  bool _recording = false;
  bool _transcribing = false;

  bool get _micActive => kIsWeb ? _recording : _listening;

  @override
  void dispose() {
    _speech.stop();
    _recorder.dispose();
    _textController.dispose();
    _amountCtrl.dispose();
    _merchantCtrl.dispose();
    super.dispose();
  }

  Future<void> _onMicTap() async {
    if (kIsWeb) {
      await _toggleWebRecording();
    } else {
      await _toggleListening();
    }
  }

  Future<void> _toggleWebRecording() async {
    if (_recording) {
      setState(() {
        _recording = false;
        _transcribing = true;
      });
      Uint8List? bytes;
      try {
        bytes = await _recorder.stop();
      } catch (_) {}
      if (!mounted) return;
      if (bytes == null || bytes.isEmpty) {
        setState(() => _transcribing = false);
        _showSnack('No audio captured. Try again.');
        return;
      }
      final text = await context
          .read<AddExpenseProvider>()
          .transcribeAudio(bytes, 'audio.wav');
      if (!mounted) return;
      setState(() => _transcribing = false);
      if (text != null && text.trim().isNotEmpty) {
        setState(() {
          _textController.text = text.trim();
          _textController.selection =
              TextSelection.collapsed(offset: _textController.text.length);
        });
      } else {
        _showSnack('Could not transcribe audio. Please type instead.');
      }
      return;
    }

    final ok = await _recorder.start();
    if (!mounted) return;
    if (!ok) {
      _showSnack('Microphone access was denied.');
      return;
    }
    setState(() => _recording = true);
  }

  Future<void> _toggleListening() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }

    if (!_speechReady) {
      _speechReady = await _speech.initialize(
        onStatus: (status) {
          if ((status == 'done' || status == 'notListening') && mounted) {
            setState(() => _listening = false);
          }
        },
        onError: (err) {
          if (!mounted) return;
          setState(() => _listening = false);
          final m = err.errorMsg.toLowerCase();
          if (m.contains('network')) {
            _showSnack(
                'Voice input needs an internet connection and Google speech '
                'services. Check your connection and try again.');
          } else if (m.contains('no match') || m.contains('speech')) {
            _showSnack("Didn't catch that — try speaking again.");
          } else {
            _showSnack('Voice input error: ${err.errorMsg}');
          }
        },
      );
    }

    if (!_speechReady) {
      _showSnack('Voice input is not available or microphone access was denied.');
      return;
    }

    _textBeforeListen = _textController.text.trim();
    setState(() => _listening = true);
    await _speech.listen(
      onResult: (result) {
        final spoken = result.recognizedWords;
        final combined =
            _textBeforeListen.isEmpty ? spoken : '$_textBeforeListen $spoken';
        setState(() {
          _textController.text = combined;
          _textController.selection =
              TextSelection.collapsed(offset: combined.length);
        });
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 4),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _submitAI() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    final provider = context.read<AddExpenseProvider>();
    final success = await provider.addFromText(text);

    if (success && mounted) {
      _textController.clear();
      setState(() => _selectedChip = null);
      _afterAdd(provider.lastCreated);
    }
  }

  Future<void> _submitManual() async {
    final amount = double.tryParse(_amountCtrl.text.trim());
    if (amount == null || amount <= 0) return;

    final provider = context.read<AddExpenseProvider>();
    final success = await provider.addManual(
      amount: amount,
      merchant: _merchantCtrl.text.trim().isNotEmpty ? _merchantCtrl.text.trim() : null,
      category: _selectedCategory,
      paymentMethod: _selectedPayment,
    );

    if (success && mounted) {
      _amountCtrl.clear();
      _merchantCtrl.clear();
      setState(() {
        _selectedCategory = 'food';
        _selectedPayment = 'cash';
      });
      _afterAdd(provider.lastCreated);
    }
  }

  /// Inserts the new expense into the dashboard for instant feedback, then shows
  /// a confirmation snackbar with an Undo action. Fields are already reset by the
  /// caller so the form is ready for the next entry.
  void _afterAdd(Transaction? created) {
    final dash = context.read<DashboardProvider>();
    if (created != null) dash.addTransaction(created);

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Expense added'),
        backgroundColor: AppColors.secondary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 4),
        action: created == null
            ? null
            : SnackBarAction(
                label: 'Undo',
                textColor: Colors.white,
                onPressed: () => dash.deleteTransaction(created.id),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AddExpenseProvider>();

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text('Log Expense', style: Theme.of(context).textTheme.headlineLarge),
              const SizedBox(height: 16),

              // Mode toggle
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(child: _ModeTab(label: 'AI / Voice', active: !_manualMode, onTap: () => setState(() => _manualMode = false))),
                    Expanded(child: _ModeTab(label: 'Manual', active: _manualMode, onTap: () => setState(() => _manualMode = true))),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              if (!_manualMode) ..._buildAIMode(provider) else ..._buildManualMode(provider),

              if (provider.loading) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(color: AppColors.secondary),
              ],
              if (provider.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(provider.error!, style: const TextStyle(color: AppColors.error)),
                ),

              if (!kIsWeb && context.watch<SmsSyncProvider>().supported) ...[
                const Divider(height: 32),
                _SmsSyncCard(onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const SmsSyncScreen()),
                )),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildAIMode(AddExpenseProvider provider) => [
    // Mic button — records on web (server transcription) or uses on-device
    // recognition on mobile.
    GestureDetector(
      onTap: _transcribing ? null : _onMicTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          color: _micActive ? AppColors.error : AppColors.primary,
          shape: BoxShape.circle,
          boxShadow: _micActive
              ? [
                  BoxShadow(
                    color: AppColors.error.withValues(alpha: 0.35),
                    blurRadius: 24,
                    spreadRadius: 4,
                  ),
                ]
              : null,
        ),
        child: _transcribing
            ? const Padding(
                padding: EdgeInsets.all(28),
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
              )
            : Icon(_micActive ? Icons.stop : Icons.mic,
                color: Colors.white, size: 36),
      ),
    ),
    const SizedBox(height: 8),
    Text(
        _transcribing
            ? 'Transcribing…'
            : _micActive
                ? 'Recording… tap to stop'
                : 'Tap to speak or type below',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.outline),
        textAlign: TextAlign.center),
    const Spacer(),
    TextField(
      controller: _textController,
      decoration: InputDecoration(
        hintText: 'e.g., Spent ₹400 on dinner at Barbeque Nation',
        prefixIcon: const Icon(Icons.auto_awesome, size: 20),
        suffixIcon: _textController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.send),
                onPressed: provider.loading ? null : _submitAI,
              )
            : null,
      ),
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) => _submitAI(),
    ),
    const SizedBox(height: 12),
    Wrap(
      spacing: 8,
      children: _quickCategories.map((cat) {
        final selected = _selectedChip == cat;
        return ChoiceChip(
          label: Text(cat),
          selected: selected,
          onSelected: (val) {
            setState(() {
              _selectedChip = val ? cat : null;
              if (val) _textController.text = '${_textController.text} $cat'.trim();
            });
          },
          selectedColor: AppColors.secondaryContainer,
          backgroundColor: AppColors.cardWhite,
          side: BorderSide(color: selected ? AppColors.secondary : AppColors.outlineVariant),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        );
      }).toList(),
    ),
    const SizedBox(height: 16),
  ];

  List<Widget> _buildManualMode(AddExpenseProvider provider) => [
    TextField(
      controller: _amountCtrl,
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(
        hintText: 'Amount',
        prefixIcon: Icon(Icons.currency_rupee),
      ),
    ),
    const SizedBox(height: 12),
    TextField(
      controller: _merchantCtrl,
      decoration: const InputDecoration(
        hintText: 'Merchant / Description (optional)',
        prefixIcon: Icon(Icons.store_outlined),
      ),
    ),
    const SizedBox(height: 12),
    DropdownButtonFormField<String>(
      value: _selectedCategory,
      decoration: const InputDecoration(labelText: 'Category'),
      items: _categories
          .map((c) => DropdownMenuItem(value: c, child: Text(c[0].toUpperCase() + c.substring(1))))
          .toList(),
      onChanged: (v) => setState(() => _selectedCategory = v!),
    ),
    const SizedBox(height: 12),
    DropdownButtonFormField<String>(
      value: _selectedPayment,
      decoration: const InputDecoration(labelText: 'Payment Method'),
      items: _paymentMethods
          .map((p) => DropdownMenuItem(value: p, child: Text(p[0].toUpperCase() + p.substring(1))))
          .toList(),
      onChanged: (v) => setState(() => _selectedPayment = v!),
    ),
    const Spacer(),
    SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: provider.loading ? null : _submitManual,
        child: const Text('Add Expense'),
      ),
    ),
    const SizedBox(height: 16),
  ];
}

class _SmsSyncCard extends StatelessWidget {
  final VoidCallback onTap;
  const _SmsSyncCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.secondaryContainer.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.secondaryContainer),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.sms_outlined, size: 20, color: AppColors.secondary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Import from SMS',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                  Text('Scan bank messages to add expenses',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.outline),
          ],
        ),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _ModeTab({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.cardWhite : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: active
              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 2))]
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? AppColors.onSurface : AppColors.outline,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}
