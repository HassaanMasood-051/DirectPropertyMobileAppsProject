class Property {
  final String id;
  final String ownerId;
  final String title;
  final String? description;
  final String propertyType; // house, apartment, plot, commercial
  final String listingType; // sale, rent
  final int price;
  final String areaName;
  final String city;
  final int? bedrooms;
  final int? bathrooms;
  final String status;
  final List<String> images;

  const Property({
    required this.id,
    required this.ownerId,
    required this.title,
    this.description,
    required this.propertyType,
    required this.listingType,
    required this.price,
    required this.areaName,
    required this.city,
    this.bedrooms,
    this.bathrooms,
    required this.status,
    required this.images,
  });

  factory Property.fromMap(Map<String, dynamic> m) {
    final imgs = List<Map<String, dynamic>>.from(m['property_images'] ?? []);
    imgs.sort((a, b) =>
        ((a['position'] ?? 0) as int).compareTo((b['position'] ?? 0) as int));
    return Property(
      id: m['id'] as String,
      ownerId: m['owner_id'] as String,
      title: m['title'] as String,
      description: m['description'] as String?,
      propertyType: m['property_type'] as String,
      listingType: m['listing_type'] as String,
      price: (m['price_pkr'] as num).toInt(),
      areaName: m['area_name'] as String,
      city: (m['city'] as String?) ?? 'Lahore',
      bedrooms: (m['bedrooms'] as num?)?.toInt(),
      bathrooms: (m['bathrooms'] as num?)?.toInt(),
      status: m['status'] as String,
      images: imgs.map((e) => e['url'] as String).toList(),
    );
  }

  String get typeLabel =>
      propertyType[0].toUpperCase() + propertyType.substring(1);

  String get listingLabel => listingType == 'sale' ? 'For Sale' : 'For Rent';

  String get location => '$areaName, $city';

  String get priceLabel {
    String base;
    if (price >= 10000000) {
      base = 'PKR ${_trim(price / 10000000)} Cr';
    } else if (price >= 100000) {
      base = 'PKR ${_trim(price / 100000)} Lakh';
    } else {
      base = 'PKR $price';
    }
    return listingType == 'rent' ? '$base / mo' : base;
  }

  static String _trim(double v) {
    final s = v.toStringAsFixed(2);
    return s.replaceFirst(RegExp(r'\.?0+$'), '');
  }
}