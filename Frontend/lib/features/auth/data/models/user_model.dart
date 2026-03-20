class UserModel {
  final int id;
  final String email;
  final String firstName;
  final String lastName;
  final String telephone;
  final String? dateNaissance;
  final String sexe;
  final String role;
  final String adresse;
  final String? photo;
  final bool isActive;
  final bool isEmailVerified;
  final String dateJoined;
  final String? lastLogin;
  final int? hopital;
  final String? hopitalNom;
  final Map<String, dynamic>? patientProfile;
  final Map<String, dynamic>? medecinProfile;
  final Map<String, dynamic>? laborantinProfile;

  UserModel({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.telephone,
    this.dateNaissance,
    required this.sexe,
    required this.role,
    this.adresse = '',
    this.photo,
    this.isActive = true,
    this.isEmailVerified = false,
    required this.dateJoined,
    this.lastLogin,
    this.hopital,
    this.hopitalNom,
    this.patientProfile,
    this.medecinProfile,
    this.laborantinProfile,
  });

  String get fullName => '$firstName $lastName';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int,
      email: json['email'] as String,
      firstName: json['first_name'] as String,
      lastName: json['last_name'] as String,
      telephone: json['telephone'] as String,
      dateNaissance: json['date_naissance'] as String?,
      sexe: json['sexe'] as String,
      role: json['role'] as String,
      adresse: json['adresse'] as String? ?? '',
      photo: json['photo'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      isEmailVerified: json['is_email_verified'] as bool? ?? false,
      dateJoined: json['date_joined'] as String,
      lastLogin: json['last_login'] as String?,
      hopital: json['hopital'] as int?,
      hopitalNom: json['hopital_nom'] as String?,
      patientProfile: json['patient_profile'] as Map<String, dynamic>?,
      medecinProfile: json['medecin_profile'] as Map<String, dynamic>?,
      laborantinProfile: json['laborantin_profile'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'first_name': firstName,
      'last_name': lastName,
      'telephone': telephone,
      'date_naissance': dateNaissance,
      'sexe': sexe,
      'role': role,
      'adresse': adresse,
      'photo': photo,
      'is_active': isActive,
      'is_email_verified': isEmailVerified,
      'date_joined': dateJoined,
      'last_login': lastLogin,
      'hopital': hopital,
      'hopital_nom': hopitalNom,
      'patient_profile': patientProfile,
      'medecin_profile': medecinProfile,
      'laborantin_profile': laborantinProfile,
    };
  }
}
