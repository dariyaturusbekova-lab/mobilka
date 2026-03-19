class UserModel {
  final String uid;
  final String email;
  final String firstName;
  final String lastName;
  final int age;
  final String country;
  final String city;
  final String budgetRange;
  final String educationLevel;
  final double gpa;
  final String fieldOfStudy;
  final String desiredProfession;
  final String preferredCountry;
  final List<String> interests;
  final bool goalGrants;
  final bool goalScholarships;
  final bool goalInternships;
  final bool goalUniversities;
  final bool goalColleges;
  final double ieltsScore;
  final bool hasCv;
  final bool hasMotivationLetter;

  const UserModel({
    required this.uid,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.age,
    required this.country,
    required this.city,
    required this.budgetRange,
    required this.educationLevel,
    required this.gpa,
    required this.fieldOfStudy,
    required this.desiredProfession,
    required this.preferredCountry,
    required this.interests,
    required this.goalGrants,
    required this.goalScholarships,
    required this.goalInternships,
    required this.goalUniversities,
    required this.goalColleges,
    required this.ieltsScore,
    required this.hasCv,
    required this.hasMotivationLetter,
  });

  String get fullName => '$firstName $lastName';

  bool get isProfileComplete =>
      firstName.isNotEmpty &&
      lastName.isNotEmpty &&
      age > 0 &&
      country.isNotEmpty &&
      city.isNotEmpty &&
      budgetRange.isNotEmpty &&
      (fieldOfStudy.isNotEmpty || desiredProfession.isNotEmpty) &&
      interests.isNotEmpty &&
      (goalGrants ||
          goalScholarships ||
          goalInternships ||
          goalUniversities ||
          goalColleges);

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'age': age,
      'country': country,
      'city': city,
      'budgetRange': budgetRange,
      'educationLevel': educationLevel,
      'gpa': gpa,
      'fieldOfStudy': fieldOfStudy,
      'desiredProfession': desiredProfession,
      'preferredCountry': preferredCountry,
      'interests': interests,
      'goalGrants': goalGrants,
      'goalScholarships': goalScholarships,
      'goalInternships': goalInternships,
      'goalUniversities': goalUniversities,
      'goalColleges': goalColleges,
      'ieltsScore': ieltsScore,
      'hasCv': hasCv,
      'hasMotivationLetter': hasMotivationLetter,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      firstName: map['firstName'] ?? '',
      lastName: map['lastName'] ?? '',
      age: (map['age'] ?? 0).toInt(),
      country: map['country'] ?? '',
      city: map['city'] ?? '',
      budgetRange: map['budgetRange'] ?? '',
      educationLevel: map['educationLevel'] ?? '',
      gpa: (map['gpa'] ?? 0).toDouble(),
      fieldOfStudy: map['fieldOfStudy'] ?? '',
      desiredProfession: map['desiredProfession'] ?? '',
      preferredCountry: map['preferredCountry'] ?? '',
      interests: List<String>.from(map['interests'] ?? []),
      goalGrants: map['goalGrants'] ?? false,
      goalScholarships: map['goalScholarships'] ?? false,
      goalInternships: map['goalInternships'] ?? false,
      goalUniversities: map['goalUniversities'] ?? false,
      goalColleges: map['goalColleges'] ?? false,
      ieltsScore: (map['ieltsScore'] ?? 0).toDouble(),
      hasCv: map['hasCv'] ?? false,
      hasMotivationLetter: map['hasMotivationLetter'] ?? false,
    );
  }
}
