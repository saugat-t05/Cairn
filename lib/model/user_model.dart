class UserModel {
  final String id;
  final String name;
  final String contact;
  final String email;
  final String? address;

  UserModel({
    required this.id,
    required this.name,
    required this.contact,
    required this.email,
    this.address,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'contact': contact,
    'email': email,
    'address': address,
  };

  factory UserModel.fromMap(Map<String, dynamic> map) => UserModel(
    id: map['id'] as String,
    name: map['name'] as String,
    contact: map['contact'] as String,
    email: map['email'] as String,
    address: map['address'] as String?,
  );
}