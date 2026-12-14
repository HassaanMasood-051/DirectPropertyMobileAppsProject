import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'staff_service.dart';
import 'staff_ui.dart';

class ManagersTab extends StatefulWidget {
  const ManagersTab({super.key});

  @override
  State<ManagersTab> createState() => _ManagersTabState();
}

class _ManagersTabState extends State<ManagersTab> {
  final _svc = StaffService();
  List<Map<String, dynamic>> _managers = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final rows = await _svc.users(['manager']);
      if (!mounted) return;
      setState(() {
        _managers = rows;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (!silent) _error = 'Could not load managers.';
      });
    }
  }

  Future<void> _add() async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _AddManagerSheet(svc: _svc),
    );
    if (added == true) {
      if (!mounted) return;
      toast(context, 'Manager added');
      _load(silent: true);
    }
  }

  Future<void> _remove(Map<String, dynamic> m) async {
    final ok = await confirmDialog(
      context,
      'Remove manager?',
      '${m['full_name']} will lose manager access and be blocked.',
      action: 'Remove',
    );
    if (!ok || !mounted) return;

    setState(() => _managers.removeWhere((x) => x['id'] == m['id']));
    try {
      await _svc.removeManager(m['id'] as String);
      if (mounted) toast(context, 'Manager removed');
    } catch (_) {
      if (mounted) toast(context, 'Action failed. Please try again.');
    } finally {
      if (mounted) _load(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.red,
        foregroundColor: Colors.white,
        onPressed: _add,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Manager'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Text('Managers',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.red));
    }
    if (_error != null) {
      return Center(
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(140, 44)),
          onPressed: _load,
          child: Text('$_error Retry'),
        ),
      );
    }
    if (_managers.isEmpty) {
      return const Center(
          child: Text('No managers yet. Tap Add Manager.',
              style: TextStyle(color: AppColors.textMuted)));
    }
    return RefreshIndicator(
      color: AppColors.red,
      onRefresh: () => _load(silent: true),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
        itemCount: _managers.length,
        separatorBuilder: (context, i) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final m = _managers[i];
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: AppColors.background,
                  child: Icon(Icons.badge_outlined, color: AppColors.red),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${m['full_name']}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${m['email']}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.red),
                  onPressed: () => _remove(m),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AddManagerSheet extends StatefulWidget {
  final StaffService svc;
  const _AddManagerSheet({required this.svc});

  @override
  State<_AddManagerSheet> createState() => _AddManagerSheetState();
}

class _AddManagerSheetState extends State<_AddManagerSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? err;
    try {
      err = await widget.svc.createManager(
        name: _name.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
      );
    } catch (e) {
      err = 'Error: $e';
    }
    if (!mounted) return;
    if (err == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _busy = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Add Manager',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              decoration: staffField('Full name', Icons.person_outline),
              validator: (v) =>
                  (v == null || v.trim().length < 2) ? 'Enter a name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: staffField('Email', Icons.mail_outline),
              validator: (v) {
                final e = v?.trim() ?? '';
                return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(e)
                    ? null
                    : 'Enter a valid email';
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              decoration: staffField('Password (min 8)', Icons.lock_outline),
              validator: (v) =>
                  (v == null || v.length < 8) ? 'At least 8 characters' : null,
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: AppColors.red)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'Creating...' : 'Create Manager'),
            ),
          ],
        ),
      ),
    );
  }
}