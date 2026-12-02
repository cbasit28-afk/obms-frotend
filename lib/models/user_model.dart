class UserModel {
  final int id;
  final String name;
  final int role;
  final String roleText;
   final String? imagePath;

  UserModel({
    required this.id,
    required this.name,
    required this.role,
    required this.roleText,
      this.imagePath,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id:       json['id'],
      name:     json['name'],
      role:     json['role'],
      roleText: json['roleText'],
      imagePath: json['imagePath'],
      
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id':       id,
      'name':     name,
      'role':     role,
      'roleText': roleText,
      'imagePath': imagePath,
    };
  }
    UserModel copyWith({String? imagePath}) {
    return UserModel(
      id: this.id,
      name: this.name,
      role: this.role,
      roleText: this.roleText,
      imagePath: imagePath ?? this.imagePath,
    );
  }
}
