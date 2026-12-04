import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../home/property.dart';
import '../home/property_card.dart';
import '../home/property_service.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _svc = PropertyService();
  List<Property> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    PropertyService.changes.addListener(_load);
  }

  @override
  void dispose() {
    PropertyService.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final items = await _svc.favorites();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load favorites.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Favorites')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.red))
          : _error != null
              ? Center(child: Text(_error!))
              : _items.isEmpty
                  ? const Center(
                      child: Text('No saved properties yet',
                          style: TextStyle(color: AppColors.textMuted)))
                  : ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: _items.length,
                      separatorBuilder: (context, i) =>
                          const SizedBox(height: 16),
                      itemBuilder: (context, i) {
                        final p = _items[i];
                        return PropertyCard(
                          property: p,
                          isFavorite: true,
                          onTap: () => context.push('/property/${p.id}'),
                          onFavorite: () => _svc.setFavorite(p.id, false),
                        );
                      },
                    ),
    );
  }
}