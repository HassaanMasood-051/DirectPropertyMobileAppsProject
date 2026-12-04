import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';
import 'property.dart';
import 'property_card.dart';
import 'property_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _types = ['All', 'House', 'Apartment', 'Plot', 'Commercial'];
  final _svc = PropertyService();

  String _type = 'All';
  String _search = '';
  bool _isOwner = false;
  bool _loading = true;
  String? _error;
  List<Property> _all = [];
  Set<String> _favs = {};

  @override
  void initState() {
    super.initState();
    _load();
    _loadRole();
    PropertyService.changes.addListener(_reloadFavs);
  }

  @override
  void dispose() {
    PropertyService.changes.removeListener(_reloadFavs);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([_svc.approved(), _svc.favoriteIds()]);
      if (!mounted) return;
      setState(() {
        _all = results[0] as List<Property>;
        _favs = results[1] as Set<String>;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load properties. Check your internet.';
        _loading = false;
      });
    }
  }

  Future<void> _reloadFavs() async {
    try {
      final ids = await _svc.favoriteIds();
      if (mounted) setState(() => _favs = ids);
    } catch (_) {}
  }

  Future<void> _loadRole() async {
    final client = Supabase.instance.client;
    final uid = client.auth.currentUser?.id;
    if (uid == null) return;
    final row = await client
        .from('profiles')
        .select('role')
        .eq('id', uid)
        .maybeSingle();
    if (!mounted) return;
    setState(() => _isOwner = row?['role'] == 'owner');
  }

  Future<void> _toggleFav(Property p) async {
    final on = !_favs.contains(p.id);
    setState(() => on ? _favs.add(p.id) : _favs.remove(p.id));
    try {
      await _svc.setFavorite(p.id, on);
    } catch (_) {
      if (!mounted) return;
      setState(() => on ? _favs.remove(p.id) : _favs.add(p.id));
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not update favorite')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final fullName = Supabase.instance.client.auth.currentUser
            ?.userMetadata?['full_name'] as String? ??
        'there';
    final firstName = fullName.split(' ').first;

    final q = _search.trim().toLowerCase();
    final results = _all.where((p) {
      final okType = _type == 'All' || p.typeLabel == _type;
      final okSearch = q.isEmpty ||
          p.title.toLowerCase().contains(q) ||
          p.location.toLowerCase().contains(q);
      return okType && okSearch;
    }).toList();

    return Scaffold(
      floatingActionButton: _isOwner
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
              onPressed: () => context.go('/add-property'),
              icon: const Icon(Icons.add),
              label: const Text('Add Property'),
            )
          : null,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hello, $firstName 👋',
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        const Text('Find your perfect place',
                            style: TextStyle(color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  Container(
                    decoration: const BoxDecoration(
                        color: AppColors.surface, shape: BoxShape.circle),
                    child: IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: _load,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: InputDecoration(
                  hintText: 'Search by title or area...',
                  hintStyle: const TextStyle(color: AppColors.textMuted),
                  prefixIcon:
                      const Icon(Icons.search, color: AppColors.textMuted),
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _types.length,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  final t = _types[i];
                  final selected = t == _type;
                  return GestureDetector(
                    onTap: () => setState(() => _type = t),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? AppColors.red : AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(t,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 14)),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Expanded(child: _body(results)),
          ],
        ),
      ),
    );
  }

  Widget _body(List<Property> results) {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.red));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(140, 44)),
              onPressed: _load,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    if (results.isEmpty) {
      return const Center(
          child: Text('No properties found',
              style: TextStyle(color: AppColors.textMuted)));
    }
    return RefreshIndicator(
      color: AppColors.red,
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
        itemCount: results.length,
        separatorBuilder: (context, index) => const SizedBox(height: 16),
        itemBuilder: (context, i) {
          final p = results[i];
          return PropertyCard(
            property: p,
            isFavorite: _favs.contains(p.id),
            onTap: () => context.push('/property/${p.id}'),
            onFavorite: () => _toggleFav(p),
          );
        },
      ),
    );
  }
}