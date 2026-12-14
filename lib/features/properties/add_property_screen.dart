import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';

class _Photo {
  final Uint8List bytes;
  final String ext;
  const _Photo(this.bytes, this.ext);
}

class AddPropertyScreen extends StatefulWidget {
  const AddPropertyScreen({super.key});

  @override
  State<AddPropertyScreen> createState() => _AddPropertyScreenState();
}

class _AddPropertyScreenState extends State<AddPropertyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _area = TextEditingController();
  final _price = TextEditingController();
  final _beds = TextEditingController();
  final _baths = TextEditingController();
  final _desc = TextEditingController();
  final List<_Photo> _photos = [];

  String _type = 'house';
  String _listing = 'sale';
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _area.dispose();
    _price.dispose();
    _beds.dispose();
    _baths.dispose();
    _desc.dispose();
    super.dispose();
  }

  void _toast(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _pickPhotos() async {
    final remaining = 10 - _photos.length;
    if (remaining <= 0) return;

    final picked = await ImagePicker()
    .pickMultiImage(imageQuality: 70, maxWidth: 1600);
    if (picked.isEmpty) return;

    for (final x in picked.take(remaining)) {
      final bytes = await x.readAsBytes();
      final dot = x.name.lastIndexOf('.');
      final ext = dot == -1 ? 'jpg' : x.name.substring(dot + 1).toLowerCase();
      _photos.add(_Photo(bytes, ext));
    }

    if (!mounted) return;
    setState(() {});
    if (picked.length > remaining) _toast('Maximum 10 photos allowed');
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_photos.isEmpty) {
      _toast('Please add at least one photo');
      return;
    }
    setState(() => _busy = true);

    final client = Supabase.instance.client;
    final uid = client.auth.currentUser!.id;
    String? propertyId;
    String? error;

    try {
      final row = await client
          .from('properties')
          .insert({
            'owner_id': uid,
            'title': _title.text.trim(),
            'description':
                _desc.text.trim().isEmpty ? null : _desc.text.trim(),
            'property_type': _type,
            'listing_type': _listing,
            'price_pkr': int.parse(_price.text.trim()),
            'area_name': _area.text.trim(),
            'bedrooms': int.tryParse(_beds.text.trim()),
            'bathrooms': int.tryParse(_baths.text.trim()),
          })
          .select('id')
          .single();
      propertyId = row['id'] as String;

      for (var i = 0; i < _photos.length; i++) {
        final p = _photos[i];
        final path =
            '$uid/$propertyId/${i}_${DateTime.now().millisecondsSinceEpoch}.${p.ext}';
        final mime = p.ext == 'jpg' ? 'jpeg' : p.ext;

        await client.storage.from('property-images').uploadBinary(
              path,
              p.bytes,
              fileOptions: FileOptions(contentType: 'image/$mime'),
            );
        final url = client.storage.from('property-images').getPublicUrl(path);

        await client.from('property_images').insert({
          'property_id': propertyId,
          'url': url,
          'position': i,
        });
      }
    } on PostgrestException catch (e) {
      error = e.message;
    } on StorageException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Something went wrong. Check your internet and try again.';
    }

    // If anything failed, remove the half-created listing.
    if (error != null && propertyId != null) {
      try {
        await client.from('properties').delete().eq('id', propertyId);
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() => _busy = false);

    if (error != null) {
      _toast(error);
    } else {
      _toast('Property submitted! It will appear after approval.');
      context.go('/home');
    }
  }

  InputDecoration _field(String hint, IconData icon) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textMuted),
        prefixIcon: Icon(icon, color: AppColors.textMuted),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.red, width: 1.5),
        ),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(text,
            style: const TextStyle(
                fontWeight: FontWeight.w600, color: AppColors.textMuted)),
      );

  Widget _choice(String value, String label, String current,
      void Function(String) onPick) {
    final selected = value == current;
    return GestureDetector(
      onTap: () => onPick(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.red : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      ),
    );
  }

  Widget _photoSection() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        if (_photos.length < 10)
          GestureDetector(
            onTap: _pickPhotos,
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.red),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo_outlined, color: AppColors.red),
                  SizedBox(height: 4),
                  Text('Add',
                      style: TextStyle(fontSize: 12, color: AppColors.red)),
                ],
              ),
            ),
          ),
        for (var i = 0; i < _photos.length; i++)
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.memory(_photos[i].bytes,
                    width: 84, height: 84, fit: BoxFit.cover),
              ),
              Positioned(
                top: 2,
                right: 2,
                child: GestureDetector(
                  onTap: () => setState(() => _photos.removeAt(i)),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                        color: Colors.black54, shape: BoxShape.circle),
                    child: const Icon(Icons.close, size: 16),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Property'),
        leading: BackButton(onPressed: () => context.go('/home')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Photos (${_photos.length}/10)'),
                _photoSection(),
                _label('Property title'),
                TextFormField(
                  controller: _title,
                  decoration: _field('e.g. Modern House', Icons.home_outlined),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.length < 5) return 'At least 5 characters';
                    if (t.length > 120) return 'Too long (max 120)';
                    return null;
                  },
                ),
                _label('Property type'),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final t in const {
                      'house': 'House',
                      'apartment': 'Apartment',
                      'plot': 'Plot',
                      'commercial': 'Commercial',
                    }.entries)
                      _choice(t.key, t.value, _type,
                          (v) => setState(() => _type = v)),
                  ],
                ),
                _label('Property for'),
                Row(
                  children: [
                    _choice('sale', 'Sale', _listing,
                        (v) => setState(() => _listing = v)),
                    const SizedBox(width: 10),
                    _choice('rent', 'Rent', _listing,
                        (v) => setState(() => _listing = v)),
                  ],
                ),
                _label('Price (PKR)'),
                TextFormField(
                  controller: _price,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration:
                      _field('e.g. 27500000', Icons.payments_outlined),
                  validator: (v) {
                    final n = int.tryParse(v?.trim() ?? '');
                    return (n == null || n <= 0) ? 'Enter a valid price' : null;
                  },
                ),
                _label('Location / Area'),
                TextFormField(
                  controller: _area,
                  decoration:
                      _field('e.g. DHA Phase 5', Icons.location_on_outlined),
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'Enter the area'
                      : null,
                ),
                _label('Bedrooms and bathrooms'),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _beds,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        decoration: _field('Beds', Icons.bed_outlined),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _baths,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        decoration: _field('Baths', Icons.bathtub_outlined),
                      ),
                    ),
                  ],
                ),
                _label('Description'),
                TextFormField(
                  controller: _desc,
                  maxLines: 4,
                  decoration: _field('Describe the property...', Icons.notes)
                      .copyWith(alignLabelWithHint: true),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(_busy ? 'Uploading...' : 'Submit'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}