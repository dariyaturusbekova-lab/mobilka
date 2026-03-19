import '../models/university_model.dart';
import '../models/user_model.dart';

class MatchService {
  const MatchService();

  double matchPercent(UserModel user, UniversityModel uni) {
    final profession = _normalizeProfession(
      user.fieldOfStudy.isNotEmpty
          ? user.fieldOfStudy
          : user.desiredProfession,
    );
    final specialization = user.interests;
    final userCountry = user.preferredCountry.isEmpty
        ? user.country
        : user.preferredCountry;

    final professionScore = _professionMatch(profession, uni);
    final specializationScore = _specializationMatch(specialization, uni);
    final countryScore = _countryMatch(userCountry, uni.country);
    final levelScore = _levelMatch(user.educationLevel, uni);
    final budgetScore = _budgetMatch(user.budgetRange, uni);

    const wProfession = 0.35;
    const wSpecialization = 0.30;
    const wCountry = 0.15;
    const wLevel = 0.10;
    const wBudget = 0.10;

    final score = (professionScore * wProfession) +
        (specializationScore * wSpecialization) +
        (countryScore * wCountry) +
        (levelScore * wLevel) +
        (budgetScore * wBudget);

    return (score * 100).clamp(0.0, 100.0);
  }

  double _professionMatch(String profession, UniversityModel uni) {
    if (profession.isEmpty) return 0;
    final normalized = profession.toLowerCase();
    final terms = _professionKeywords[normalized] ?? [normalized];
    final fields = _fieldsFor(uni);
    final haystack = [
      ...fields,
      ...uni.tags,
      ...uni.subfields,
    ].join(' ').toLowerCase();
    for (final field in fields) {
      if (field.toLowerCase() == normalized) return 1;
    }
    for (final term in terms) {
      if (haystack.contains(term.toLowerCase())) return 1;
    }
    return 0;
  }

  double _specializationMatch(List<String> specialization, UniversityModel uni) {
    if (specialization.isEmpty) return 0;
    final haystack = [
      ...uni.subfields,
      ...uni.programs,
      ...uni.tags,
    ].join(' ').toLowerCase();
    int matched = 0;
    for (final spec in specialization) {
      final lowered = spec.toLowerCase();
      if (lowered.isEmpty) continue;
      if (haystack.contains(lowered)) matched += 1;
    }
    return matched / specialization.length;
  }

  double _countryMatch(String userCountry, String uniCountry) {
    if (userCountry.isEmpty || userCountry == 'Any country') return 0;
    return uniCountry.toLowerCase().contains(userCountry.toLowerCase()) ? 1 : 0;
  }

  double _budgetMatch(String userBudget, UniversityModel uni) {
    if (userBudget.isEmpty) return 0;
    final normalizedUser = _normalizeBudget(userBudget);
    final budgets = _budgetsFor(uni).map(_normalizeBudget).toList();
    if (budgets.contains(normalizedUser)) return 1;
    if (normalizedUser == 'Medium budget' &&
        (budgets.contains('Low budget') || budgets.contains('High budget'))) {
      return 0.6;
    }
    if (normalizedUser == 'Low budget' &&
        budgets.contains('Medium budget')) {
      return 0.6;
    }
    if (normalizedUser == 'High budget' &&
        budgets.contains('Medium budget')) {
      return 0.6;
    }
    if (normalizedUser == 'Fully funded' &&
        (budgets.contains('Low budget') ||
            budgets.contains('Medium budget'))) {
      return 0.6;
    }
    return 0;
  }

  double _levelMatch(String userLevel, UniversityModel uni) {
    if (userLevel.isEmpty) return 0;
    final levels = _levelsFor(uni);
    return levels.any(
            (level) => level.toLowerCase().contains(userLevel.toLowerCase()))
        ? 1
        : 0;
  }

  String _normalizeProfession(String profession) {
    return profession.trim().toLowerCase();
  }

  bool isRelevant(UserModel user, UniversityModel uni) {
    final profession = _normalizeProfession(
      user.fieldOfStudy.isNotEmpty
          ? user.fieldOfStudy
          : user.desiredProfession,
    );
    final specialization = user.interests;
    final professionMatch = _professionMatch(profession, uni);
    final specializationMatch = _specializationMatch(specialization, uni);
    if (profession.isEmpty && specialization.isEmpty) return true;
    if (profession.isNotEmpty && specialization.isEmpty) {
      return professionMatch > 0;
    }
    if (profession.isEmpty && specialization.isNotEmpty) {
      return specializationMatch > 0;
    }
    return professionMatch > 0 || specializationMatch > 0;
  }

  List<String> _fieldsFor(UniversityModel uni) {
    if (uni.fields.isNotEmpty) return uni.fields;
    if (uni.field.isNotEmpty) return [uni.field];
    return const [];
  }

  List<String> _levelsFor(UniversityModel uni) {
    if (uni.degreeLevels.isNotEmpty) return uni.degreeLevels;
    if (uni.level.isNotEmpty) return [uni.level];
    return const [];
  }

  List<String> _budgetsFor(UniversityModel uni) {
    if (uni.budgetTypes.isNotEmpty) return uni.budgetTypes;
    if (uni.budgetRange.isNotEmpty) return [uni.budgetRange];
    return const [];
  }

  String _normalizeBudget(String value) {
    switch (value.trim().toLowerCase()) {
      case 'low':
        return 'Low budget';
      case 'medium':
        return 'Medium budget';
      case 'high':
        return 'High budget';
      case 'free':
        return 'Fully funded';
      default:
        return value;
    }
  }
}

const Map<String, List<String>> _professionKeywords = {
  'it': [
    'it',
    'computer',
    'software',
    'data',
    'information technology',
    'cyber',
    'ai',
    'machine learning',
  ],
  'medicine': [
    'medicine',
    'medical',
    'health',
    'nursing',
    'pharmacy',
    'biomedical',
  ],
  'business': [
    'business',
    'economics',
    'finance',
    'management',
    'marketing',
    'accounting',
    'entrepreneurship',
  ],
  'engineering': [
    'engineering',
    'mechanical',
    'electrical',
    'civil',
    'industrial',
  ],
  'education': [
    'education',
    'teaching',
    'pedagogy',
  ],
  'law': [
    'law',
    'legal',
    'international law',
  ],
  'design': [
    'design',
    'ux',
    'ui',
    'graphic',
    'architecture',
  ],
  'finance': [
    'finance',
    'accounting',
    'fintech',
    'investment',
  ],
  'marketing': [
    'marketing',
    'digital marketing',
    'brand',
  ],
  'data science': [
    'data science',
    'data analytics',
    'machine learning',
    'ai',
  ],
  'architecture': [
    'architecture',
    'urban design',
  ],
  'biology': [
    'biology',
    'biomedical',
    'genetics',
  ],
  'chemistry': [
    'chemistry',
    'chemical',
  ],
  'psychology': [
    'psychology',
    'cognitive',
    'clinical',
  ],
};
