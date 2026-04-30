class UserModel {
  final int id;
  final String name;
  final int role;
  final String roleText;

  UserModel({
    required this.id,
    required this.name,
    required this.role,
    required this.roleText,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id:       json['id'],
      name:     json['name'],
      role:     json['role'],
      roleText: json['roleText'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id':       id,
      'name':     name,
      'role':     role,
      'roleText': roleText,
    };
  }
}