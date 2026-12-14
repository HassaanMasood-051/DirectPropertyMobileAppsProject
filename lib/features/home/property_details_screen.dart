import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../chat/chat_service.dart';

import '../../core/theme.dart';
import 'property.dart';
import 'property_service.dart';

class PropertyDetailsScreen extends StatefulWidget {
  final String propertyId;
  const PropertyDetailsScreen({super.key, required this.propertyId});

  @override
  State<PropertyDetailsScreen> createState() => _PropertyDetailsScreenState();
}

class _PropertyDetailsScreenState extends State<PropertyDetailsScreen> {
  final _svc = PropertyService();
  Property? _p;
  String _owner = '';
  bool _fav = false;
  bool _loading = true;
  String? _error;
  int _page = 0;
    bool _contacting = false;

  Future<void> _contact() async {
    if (_contacting) return;
    setState(() => _contacting = true);
    try {
      final id = await ChatService().startConversation(_p!.id);
      if (!mounted) return;
      context.push('/chat/$id');
    } on PostgrestException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open the chat.')));
      }
    } finally {
      if (mounted) setState(() => _contacting = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await _svc.byId(widget.propertyId);
      final owner = await _svc.ownerName(p.ownerId);
      final favs = await _svc.favoriteIds();
      if (!mounted) return;
      setState(() {
        _p = p;
        _owner = owner;
        _fav = favs.contains(p.id);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load this property.';
        _loading = false;
      });
    }
  }

  void _back() => context.canPop() ? context.pop() : context.go('/home');

  Future<void> _toggleFav() async {
    final on = !_fav;
    setState(() => _fav = on);
    try {
      await _svc.setFavorite(_p!.id, on);
    } catch (_) {
      if (mounted) setState(() => _fav = !on);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator(color: AppColors.red)));
    }
    final p = _p;
    if (p == null) {
      return Scaffold(
        appBar: AppBar(leading: BackButton(onPressed: _back)),
        body: Center(child: Text(_error ?? 'Not found')),
      );
    }

    final myId = Supabase.instance.client.auth.currentUser?.id;
    final isMine = p.ownerId == myId;

    return Scaffold(
      bottomNavigationBar: isMine
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: FilledButton(
                  onPressed: _contacting ? null : _contact,
                  child: Text(_contacting ? 'Opening chat...' : 'Contact Owner'),
                ),
              ),
            ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 320,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (p.images.isEmpty)
                  Image.asset('assets/images/house.png', fit: BoxFit.cover)
                else
                  PageView.builder(
                    itemCount: p.images.length,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (context, i) => Image.network(
                      p.images[i],
                      fit: BoxFit.cover,
                      errorBuilder: (context, e, s) =>
                          const ColoredBox(color: AppColors.surface),
                    ),
                  ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _circle(Icons.arrow_back, _back),
                          _circle(
                            _fav ? Icons.favorite : Icons.favorite_border,
                            _toggleFav,
                            color: _fav ? AppColors.red : Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (p.images.length > 1)
                  Positioned(
                    right: 14,
                    bottom: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(12)),
                      child: Text('${_page + 1}/${p.images.length}',
                          style: const TextStyle(fontSize: 12)),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: AppColors.red,
                      borderRadius: BorderRadius.circular(8)),
                  child: Text(p.listingLabel,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 12),
                Text(p.title,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Row(children: [
                  const Icon(Icons.location_on,
                      size: 16, color: AppColors.red),
                  const SizedBox(width: 4),
                  Expanded(
                      child: Text(p.location,
                          style:
                              const TextStyle(color: AppColors.textMuted))),
                ]),
                const SizedBox(height: 12),
                Text(p.priceLabel,
                    style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.red)),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _stat(Icons.bed_outlined, '${p.bedrooms ?? '-'}', 'Beds'),
                    _stat(Icons.bathtub_outlined, '${p.bathrooms ?? '-'}',
                        'Baths'),
                    _stat(Icons.home_work_outlined, p.typeLabel, 'Type'),
                  ],
                ),
                const SizedBox(height: 24),
                const Text('Description',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                  (p.description == null || p.description!.isEmpty)
                      ? 'No description provided.'
                      : p.description!,
                  style: const TextStyle(
                      color: AppColors.textMuted, height: 1.5),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: AppColors.background,
                        child: Icon(Icons.person, color: AppColors.red),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_owner,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            const Text('Owner Listed',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      const Icon(Icons.verified, color: AppColors.green),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _circle(IconData icon, VoidCallback onTap,
      {Color color = Colors.white}) {
    return Container(
      decoration:
          const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
      child: IconButton(icon: Icon(icon, color: color), onPressed: onTap),
    );
  }

  Widget _stat(IconData icon, String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppColors.textMuted),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(label,
              style:
                  const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}