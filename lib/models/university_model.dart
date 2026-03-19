class ScholarshipModel {
  final String name;
  final String coverage;
  final String deadline;
  final String eligibility;
  final List<String> documentsRequired;

  const ScholarshipModel({
    required this.name,
    required this.coverage,
    required this.deadline,
    required this.eligibility,
    required this.documentsRequired,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'coverage': coverage,
      'deadline': deadline,
      'eligibility': eligibility,
      'documentsRequired': documentsRequired,
    };
  }

  factory ScholarshipModel.fromMap(Map<String, dynamic> map) {
    return ScholarshipModel(
      name: map['name'] ?? '',
      coverage: map['coverage'] ?? '',
      deadline: map['deadline'] ?? '',
      eligibility: map['eligibility'] ?? '',
      documentsRequired: List<String>.from(map['documentsRequired'] ?? []),
    );
  }
}

class UniversityModel {
  final String id;
  final String name;
  final String country;
  final String city;
  final String type;
  final String field;
  final String level;
  final String imageUrl;
  final String about;
  final List<String> programs;
  final List<String> fields;
  final List<String> subfields;
  final List<String> degreeLevels;
  final List<String> budgetTypes;
  final List<String> tags;
  final double minGpa;
  final String requirements;
  final String deadline;
  final String budgetRange;
  final int popularity;
  final List<ScholarshipModel> scholarships;

  const UniversityModel({
    required this.id,
    required this.name,
    required this.country,
    required this.city,
    required this.type,
    required this.field,
    required this.level,
    required this.imageUrl,
    required this.about,
    required this.programs,
    this.fields = const [],
    this.subfields = const [],
    this.degreeLevels = const [],
    this.budgetTypes = const [],
    required this.tags,
    required this.minGpa,
    required this.requirements,
    required this.deadline,
    required this.budgetRange,
    required this.popularity,
    required this.scholarships,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'country': country,
      'city': city,
      'type': type,
      'field': field,
      'level': level,
      'imageUrl': imageUrl,
      'about': about,
      'programs': programs,
      'fields': fields,
      'subfields': subfields,
      'degreeLevels': degreeLevels,
      'budgetTypes': budgetTypes,
      'tags': tags,
      'minGpa': minGpa,
      'requirements': requirements,
      'deadline': deadline,
      'budgetRange': budgetRange,
      'popularity': popularity,
      'scholarships': scholarships.map((e) => e.toMap()).toList(),
    };
  }

  factory UniversityModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final mappedFields = List<String>.from(map['fields'] ?? []);
    final mappedDegrees = List<String>.from(map['degreeLevels'] ?? []);
    final mappedBudgets = List<String>.from(map['budgetTypes'] ?? []);
    final fallbackField = map['field'] ?? '';
    final fallbackLevel = map['level'] ?? '';
    final fallbackBudget = map['budgetRange'] ?? '';
    return UniversityModel(
      id: id ?? map['id'] ?? '',
      name: map['name'] ?? '',
      country: map['country'] ?? '',
      city: map['city'] ?? '',
      type: map['type'] ?? 'university',
      field: fallbackField,
      level: fallbackLevel,
      imageUrl: map['imageUrl'] ?? '',
      about: map['about'] ?? '',
      programs: List<String>.from(map['programs'] ?? []),
      fields: mappedFields.isNotEmpty
          ? mappedFields
          : (fallbackField.isEmpty ? const [] : [fallbackField]),
      subfields: List<String>.from(map['subfields'] ?? []),
      degreeLevels: mappedDegrees.isNotEmpty
          ? mappedDegrees
          : (fallbackLevel.isEmpty ? const [] : [fallbackLevel]),
      budgetTypes: mappedBudgets.isNotEmpty
          ? mappedBudgets
          : (fallbackBudget.isEmpty ? const [] : [fallbackBudget]),
      tags: List<String>.from(map['tags'] ?? []),
      minGpa: (map['minGpa'] ?? 0).toDouble(),
      requirements: map['requirements'] ?? '',
      deadline: map['deadline'] ?? '',
      budgetRange: map['budgetRange'] ?? '',
      popularity: (map['popularity'] ?? 0).toInt(),
      scholarships: (map['scholarships'] as List<dynamic>? ?? [])
          .map((e) => ScholarshipModel.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
