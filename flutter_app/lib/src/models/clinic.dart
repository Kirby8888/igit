class Clinic {
  const Clinic({
    required this.id,
    required this.name,
    this.city,
    this.address,
    this.phone,
    this.email,
    this.description,
    this.imageUrl,
  });

  final int id;
  final String name;
  final String? city;
  final String? address;
  final String? phone;
  final String? email;
  final String? description;
  final String? imageUrl;

  factory Clinic.fromJson(Map<String, dynamic> json) {
    return Clinic(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      city: json['city'] as String?,
      address: json['address'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      description: json['description'] as String?,
      imageUrl: json['image_url'] as String?,
    );
  }
}
