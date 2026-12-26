/// Someone to text when the hiker needs help.
class EmergencyContact {
  final String id;
  final String name;
  final String phone;

  const EmergencyContact({
    this.id = '',
    required this.name,
    required this.phone,
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'phone': phone,
  };

  factory EmergencyContact.fromMap(String id, Map<String, dynamic> map) =>
      EmergencyContact(
        id: id,
        name: map['name'] as String? ?? '',
        phone: map['phone'] as String? ?? '',
      );
}