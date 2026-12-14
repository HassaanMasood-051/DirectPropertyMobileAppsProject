import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../visits/visit_flow.dart';

import '../../core/theme.dart';
import 'chat_service.dart';

const _okGreen = Color(0xFF34D399);

class ChatScreen extends StatefulWidget {
  final String conversationId;
  const ChatScreen({super.key, required this.conversationId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _svc = ChatService();
  final _text = TextEditingController();
  late final Stream<List<Map<String, dynamic>>> _stream;
  Map<String, dynamic>? _info;
  bool _marking = false;
  bool _sending = false;
  bool _buyer = false;

  @override
  void initState() {
    super.initState();
    _stream = _svc.messages(widget.conversationId);
    _loadInfo();
    _markRead();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  String _err(Object e) =>
      e is PostgrestException ? e.message : 'Something went wrong. Try again.';

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _loadInfo() async {
    try {
      final all = await _svc.conversations();
      final found = all.where((c) => c['id'] == widget.conversationId);
      if (!mounted || found.isEmpty) return;
      final buyer = await _svc.amBuyer(widget.conversationId);
      if (!mounted) return;
      setState(() {
        _info = found.first;
        _buyer = buyer;
      });
    } catch (_) {}
  }

  Future<void> _markRead() async {
    if (_marking) return;
    _marking = true;
    try {
      await _svc.markRead(widget.conversationId);
    } catch (_) {
    } finally {
      _marking = false;
    }
  }

  Future<void> _send() async {
    final t = _text.text.trim();
    if (t.isEmpty || _sending) return;
    _text.clear();
    setState(() => _sending = true);
    try {
      await _svc.sendText(widget.conversationId, t);
    } catch (e) {
      if (mounted) {
        _text.text = t;
        _toast(_err(e));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _makeOffer() async {
    final amount = await showDialog<int>(
        context: context,
        builder: (_) => const _AmountDialog(title: 'Make an offer'));
    if (amount == null) return;
    try {
      await _svc.sendOffer(widget.conversationId, amount);
    } catch (e) {
      if (mounted) _toast(_err(e));
    }
  }

  Future<void> _respond(String messageId, String action) async {
    int? counter;
    if (action == 'counter') {
      counter = await showDialog<int>(
          context: context,
          builder: (_) => const _AmountDialog(title: 'Counter offer'));
      if (counter == null) return;
    }
    try {
      await _svc.respond(messageId, action, counter: counter);
    } catch (e) {
      if (mounted) _toast(_err(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    return Scaffold(
      appBar: AppBar(
        actions: [
          if (_buyer && info != null)
            IconButton(
              tooltip: 'Schedule a visit',
              icon: const Icon(Icons.event_available_outlined,
                  color: AppColors.red),
              onPressed: () =>
                  requestVisitFlow(context, info['property_id'] as String),
            ),
        ],
        leading: BackButton(
            onPressed: () =>
                context.canPop() ? context.pop() : context.go('/messages')),
        title: GestureDetector(
          onTap: info == null
              ? null
              : () => context.push('/property/${info['property_id']}'),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text((info?['other_name'] as String?) ?? 'Chat',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700)),
              if (info != null)
                Text('${info['property_title']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.red)),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          if (info != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppColors.surface,
              child: Text(
                'Listed at ${pkr(info['price_pkr'] as num)}   •   tap the title to view the property',
                style:
                    const TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _stream,
              builder: (context, snap) {
                if (snap.hasError) {
                  return const Center(
                      child: Text('Could not load messages.',
                          style: TextStyle(color: AppColors.textMuted)));
                }
                if (!snap.hasData) {
                  return const Center(
                      child: CircularProgressIndicator(color: AppColors.red));
                }
                final msgs = snap.data!;
                final hasUnread = msgs.any((m) =>
                    m['sender_id'] != _svc.myId && m['read_at'] == null);
                if (hasUnread) {
                  WidgetsBinding.instance
                      .addPostFrameCallback((_) => _markRead());
                }
                if (msgs.isEmpty) {
                  return const Center(
                    child: Text('Say hello, or make an offer',
                        style: TextStyle(color: AppColors.textMuted)),
                  );
                }
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(14),
                  itemCount: msgs.length,
                  itemBuilder: (context, i) =>
                      _bubble(msgs[msgs.length - 1 - i]),
                );
              },
            ),
          ),
          _inputBar(),
        ],
      ),
    );
  }

  Widget _inputBar() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            IconButton(
              tooltip: 'Make an offer',
              icon: const Icon(Icons.local_offer_outlined,
                  color: AppColors.red),
              onPressed: _makeOffer,
            ),
            Expanded(
              child: TextField(
                controller: _text,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                minLines: 1,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  hintStyle: const TextStyle(color: AppColors.textMuted),
                  filled: true,
                  fillColor: AppColors.background,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              decoration: const BoxDecoration(
                  color: AppColors.red, shape: BoxShape.circle),
              child: IconButton(
                icon: const Icon(Icons.send, color: Colors.white, size: 20),
                onPressed: _send,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(Map<String, dynamic> m) {
    final kind = m['kind'] as String;
    final mine = m['sender_id'] == _svc.myId;

    if (kind == 'event') {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12)),
            child: Text('${m['body']}',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textMuted)),
          ),
        ),
      );
    }

    final maxW = MediaQuery.of(context).size.width * 0.75;
    final time = clock('${m['created_at']}');

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxW),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
        decoration: BoxDecoration(
          color: mine ? AppColors.redDark : AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 4),
            bottomRight: Radius.circular(mine ? 4 : 16),
          ),
          border: kind == 'offer'
              ? Border.all(color: AppColors.red, width: 1)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (kind == 'offer') _offerContent(m, mine)
            else Text('${m['body']}', style: const TextStyle(height: 1.3)),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: Text(time,
                  style: const TextStyle(
                      fontSize: 10, color: AppColors.textMuted)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _offerContent(Map<String, dynamic> m, bool mine) {
    final status = (m['offer_status'] as String?) ?? 'pending';
    final amount = (m['offer_amount'] as num).toInt();
    final id = m['id'] as String;

    Widget footer;
    if (status == 'pending') {
      footer = mine
          ? const Text('Waiting for a response...',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted))
          : Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(38),
                            backgroundColor: AppColors.green),
                        onPressed: () => _respond(id, 'accept'),
                        child: const Text('Accept'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(38)),
                        onPressed: () => _respond(id, 'reject'),
                        child: const Text('Decline'),
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () => _respond(id, 'counter'),
                  child: const Text('Counter offer'),
                ),
              ],
            );
    } else {
      final label = const {
            'accepted': 'Accepted ✓',
            'rejected': 'Declined',
            'countered': 'Countered',
          }[status] ??
          status;
      footer = Text(label,
          style: TextStyle(
              fontWeight: FontWeight.w700,
              color: status == 'accepted' ? _okGreen : AppColors.textMuted));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(mine ? 'YOUR OFFER' : 'OFFER',
            style: const TextStyle(
                fontSize: 11,
                letterSpacing: 1,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(pkr(amount),
            style:
                const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        footer,
      ],
    );
  }
}

class _AmountDialog extends StatefulWidget {
  final String title;
  const _AmountDialog({required this.title});

  @override
  State<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<_AmountDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _submit() {
    final v = int.tryParse(_c.text.trim());
    if (v != null && v > 0) Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(widget.title),
      content: TextField(
        controller: _c,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          hintText: 'Amount in PKR, e.g. 25000000',
          hintStyle: const TextStyle(color: AppColors.textMuted),
          prefixIcon: const Icon(Icons.payments_outlined),
          filled: true,
          fillColor: AppColors.background,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        TextButton(onPressed: _submit, child: const Text('Send')),
      ],
    );
  }
}