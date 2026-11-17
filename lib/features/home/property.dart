class Property {
  final String id;
  final String title;
  final String location;
  final String price; // text for now, e.g. "PKR 2.75 Cr"
  final String type; // House, Apartment, Plot, Commercial
  final String listingType; // For Sale or For Rent

  const Property({
    required this.id,
    required this.title,
    required this.location,
    required this.price,
    required this.type,
    required this.listingType,
  });
}

// Sample data. We replace this with real data from Supabase in Step 6.
const sampleProperties = [
  Property(
      id: '1',
      title: 'Modern House',
      location: 'DHA Phase 1, Lahore',
      price: 'PKR 2.75 Cr',
      type: 'House',
      listingType: 'For Sale'),
  Property(
      id: '2',
      title: 'Luxury Villa',
      location: 'Bahria Town, Lahore',
      price: 'PKR 3.50 Cr',
      type: 'House',
      listingType: 'For Sale'),
  Property(
      id: '3',
      title: 'Apartment in Gulberg',
      location: 'Gulberg III, Lahore',
      price: 'PKR 1.20 Cr',
      type: 'Apartment',
      listingType: 'For Sale'),
  Property(
      id: '4',
      title: '10 Marla Plot',
      location: 'Model Town, Lahore',
      price: 'PKR 3.00 Cr',
      type: 'Plot',
      listingType: 'For Sale'),
  Property(
      id: '5',
      title: 'Commercial Building',
      location: 'MM Alam Road, Lahore',
      price: 'PKR 8.00 Cr',
      type: 'Commercial',
      listingType: 'For Rent'),
];