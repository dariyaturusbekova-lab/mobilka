import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/university_model.dart';
import '../models/user_model.dart';
import 'app_mode.dart';

class FirestoreService {
  FirestoreService._();

  static final FirestoreService instance = FirestoreService._();

  // In demo mode we keep everything in memory so the app works without Firebase setup.
  final _demoUsers = <String, UserModel>{};
  final _demoFavorites = <String, Set<String>>{};
  final _demoFavoritesController =
      StreamController<Map<String, Set<String>>>.broadcast();

  final List<UniversityModel> _demoUniversities = _buildSampleUniversities();
  final _combinedUniversitiesController =
      StreamController<List<UniversityModel>>.broadcast();
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _firestoreSub;
  bool _universitiesStreamInitialized = false;
  List<UniversityModel> _latestFirestore = [];
  List<UniversityModel> _externalUniversities = [];
  bool _externalLoading = false;
  bool _externalLoaded = false;

  Future<UserModel?> getUser(String uid) async {
    if (AppMode.isDemo) {
      if (_demoUsers.containsKey(uid)) return _demoUsers[uid];
      final loaded = await _loadDemoUser(uid);
      return loaded;
    }
    final doc =await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromMap(doc.data() ?? {});
  }

  Stream<UserModel?> userStream(String uid) {
    if (AppMode.isDemo) {
      _loadDemoUser(uid);
      return Stream<UserModel?>.periodic(
        const Duration(milliseconds: 400),
        (_) => _demoUsers[uid],
      ).startWith(_demoUsers[uid]);
    }
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? UserModel.fromMap(doc.data() ?? {}) : null);
  }

  Future<void> saveUser(UserModel user) async {
    if (AppMode.isDemo) {
      _demoUsers[user.uid] = user;
      await _saveDemoUser(user);
      return;
    }
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set(user.toMap(), SetOptions(merge: true));
  }

  Future<void> updateUser(UserModel user) async {
    await saveUser(user);
  }

  Stream<List<UniversityModel>> universitiesStream() {
    if (!_universitiesStreamInitialized) {
      _universitiesStreamInitialized = true;
      _emitCombined();

      if (AppMode.isDemo) {
        _latestFirestore = _demoUniversities;
        _emitCombined();
        _loadExternalUniversities();
      } else {
        _firestoreSub?.cancel();
        _firestoreSub = FirebaseFirestore.instance
            .collection('universities')
            .snapshots()
            .listen((snapshot) {
          _latestFirestore = snapshot.docs
              .map((doc) => UniversityModel.fromMap(doc.data(), id: doc.id))
              .toList();
          _emitCombined();
        });
        _loadExternalUniversities();
      }
    }
    return _combinedUniversitiesController.stream.startWith(_currentCombined());
  }

  Future<void> ensureSampleUniversities() async {
    if (AppMode.isDemo) {
      return;
    }
    final ref = FirebaseFirestore.instance.collection('universities');
    final snapshot = await ref.limit(1).get();
    if (snapshot.docs.isNotEmpty) return;

    for (final uni in _demoUniversities) {
      await ref.doc(uni.id).set(uni.toMap());
    }
  }

  Stream<List<String>> favoritesStream(String uid) {
    if (AppMode.isDemo) {
      _demoFavorites.putIfAbsent(uid, () => <String>{});
      _loadDemoFavorites(uid);
      return _demoFavoritesController.stream.map(
        (map) => (map[uid] ?? <String>{}).toList(),
      ).startWith(_demoFavorites[uid]!.toList());
    }
    return FirebaseFirestore.instance
        .collection('favorites')
        .doc(uid)
        .collection('items')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toList());
  }

  Future<void> addFavorite(String uid, String universityId) async {
    if (AppMode.isDemo) {
      _demoFavorites.putIfAbsent(uid, () => <String>{});
      _demoFavorites[uid]!.add(universityId);
      _demoFavoritesController.add(_demoFavorites);
      await _saveDemoFavorites(uid);
      return;
    }
    await FirebaseFirestore.instance
        .collection('favorites')
        .doc(uid)
        .collection('items')
        .doc(universityId)
        .set({'createdAt': DateTime.now().toIso8601String()});
  }

  Future<void> removeFavorite(String uid, String universityId) async {
    if (AppMode.isDemo) {
      _demoFavorites.putIfAbsent(uid, () => <String>{});
      _demoFavorites[uid]!.remove(universityId);
      _demoFavoritesController.add(_demoFavorites);
      await _saveDemoFavorites(uid);
      return;
    }
    await FirebaseFirestore.instance
        .collection('favorites')
        .doc(uid)
        .collection('items')
        .doc(universityId)
        .delete();
  }

  Future<bool> isFavorite(String uid, String universityId) async {
    if (AppMode.isDemo) {
      await _loadDemoFavorites(uid);
      return _demoFavorites[uid]?.contains(universityId) ?? false;
    }
    final doc = await FirebaseFirestore.instance
        .collection('favorites')
        .doc(uid)
        .collection('items')
        .doc(universityId)
        .get();
    return doc.exists;
  }

  Future<void> _saveDemoUser(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'demo_user_${user.uid}',
      jsonEncode(user.toMap()),
    );
  }

  Future<UserModel?> _loadDemoUser(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('demo_user_$uid');
    if (raw == null) return null;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final user = UserModel.fromMap(map);
    _demoUsers[uid] = user;
    return user;
  }

  Future<void> _saveDemoFavorites(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final list = _demoFavorites[uid]?.toList() ?? [];
    await prefs.setString('demo_favs_$uid', jsonEncode(list));
  }

  Future<void> _loadDemoFavorites(String uid) async {
    if (_demoFavorites[uid]?.isNotEmpty ?? false) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('demo_favs_$uid');
    if (raw == null) return;
    final list = (jsonDecode(raw) as List<dynamic>)
        .map((e) => e.toString())
        .toSet();
    _demoFavorites[uid] = list;
    _demoFavoritesController.add(_demoFavorites);
  }

  void _emitCombined() {
    _combinedUniversitiesController.add(_currentCombined());
  }

  List<UniversityModel> _currentCombined() {
    final combined = <UniversityModel>[
      ..._latestFirestore,
      ..._externalUniversities,
    ];
    final unique = <String, UniversityModel>{};
    for (final uni in combined) {
      unique[uni.id] = uni;
    }
    return unique.values.toList();
  }

  Future<void> _loadExternalUniversities() async {
    if (_externalLoading || _externalLoaded) return;
    _externalLoading = true;
    try {
      _externalUniversities = await _fetchExternalUniversities();
      _externalLoaded = true;
      _emitCombined();
    } catch (_) {
      _externalLoaded = true;
    } finally {
      _externalLoading = false;
    }
  }

  Future<List<UniversityModel>> _fetchExternalUniversities() async {
    const sources = [
      'https://universities.hipolabs.com/search?country=Kazakhstan',
      'https://universities.hipolabs.com/search?country=United+States',
      'https://universities.hipolabs.com/search?country=United+Kingdom',
      'https://universities.hipolabs.com/search?country=China',
    ];

    final results = <UniversityModel>[];
    int index = 0;

    for (final url in sources) {
      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) continue;
      final data = jsonDecode(response.body) as List<dynamic>;
      for (final raw in data) {
        final map = Map<String, dynamic>.from(raw as Map);
        final name = (map['name'] ?? '').toString();
        final country = (map['country'] ?? '').toString();
        final state = (map['state-province'] ?? '').toString();
        if (name.isEmpty || country.isEmpty) continue;
        index += 1;
        final type = _guessType(name);
        final field = _guessField(name);
        final subfields = _subfieldsForField(field);
        final tags = _guessTags(name, field);
        results.add(
          UniversityModel(
            id: 'ext_${_slugify(country)}_${_slugify(name)}_$index',
            name: name,
            country: country,
            city: state,
            type: type,
            field: field,
            level: 'Bachelor',
            imageUrl: _imageForIndex(index),
            about: '$name is a recognized $type in $country.',
            programs: _programsForField(field),
            subfields: subfields,
            fields: [field],
            degreeLevels: const ['Bachelor'],
            budgetTypes: [_budgetForCountry(country)],
            tags: tags,
            minGpa: 3.0,
            requirements: 'IELTS 6.0+, CV, motivation letter.',
            deadline: '2026-06-30',
            budgetRange: _budgetForCountry(country),
            popularity: _popularityForName(name),
            scholarships: const [],
          ),
        );
        if (results.length >= 400) {
          return results;
        }
      }
    }
    return results;
  }

  String _slugify(String value) {
    final lowered = value.toLowerCase();
    return lowered
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
  }

  String _guessType(String name) {
    final lowered = name.toLowerCase();
    if (lowered.contains('college')) return 'college';
    if (lowered.contains('institute') || lowered.contains('academy')) {
      return 'university';
    }
    return 'university';
  }

  String _guessField(String name) {
    final lowered = name.toLowerCase();
    if (lowered.contains('law')) return 'Law';
    if (lowered.contains('education') || lowered.contains('pedagog')) {
      return 'Education';
    }
    if (lowered.contains('finance') || lowered.contains('bank')) {
      return 'Finance';
    }
    if (lowered.contains('marketing')) return 'Marketing';
    if (lowered.contains('data')) return 'Data Science';
    if (lowered.contains('architecture')) return 'Architecture';
    if (lowered.contains('biology') || lowered.contains('biolog')) {
      return 'Biology';
    }
    if (lowered.contains('chemistry') || lowered.contains('chemical')) {
      return 'Chemistry';
    }
    if (lowered.contains('psychology') || lowered.contains('psych')) {
      return 'Psychology';
    }
    if (lowered.contains('medical') || lowered.contains('health')) {
      return 'Medicine';
    }
    if (lowered.contains('business') || lowered.contains('economics')) {
      return 'Business';
    }
    if (lowered.contains('technology') || lowered.contains('technical')) {
      return 'IT';
    }
    if (lowered.contains('design') || lowered.contains('art')) {
      return 'Design';
    }
    if (lowered.contains('engineering')) return 'Engineering';
    return 'General';
  }

  List<String> _guessTags(String name, String field) {
    final tags = <String>[];
    if (field != 'General') tags.add(field);
    final lowered = name.toLowerCase();
    if (lowered.contains('tech') || lowered.contains('technology')) {
      tags.add('Tech');
    }
    if (lowered.contains('research')) tags.add('Research');
    if (tags.isEmpty) tags.add('General');
    return tags;
  }

  List<String> _programsForField(String field) {
    switch (field) {
      case 'IT':
        return ['BSc Computer Science', 'BSc Software Engineering'];
      case 'Data Science':
        return ['BSc Data Science', 'BSc Artificial Intelligence'];
      case 'Engineering':
        return ['BEng Mechanical Engineering', 'BEng Electrical Engineering'];
      case 'Education':
        return ['BA Education', 'BEd Teaching'];
      case 'Law':
        return ['LLB Law', 'BA International Law'];
      case 'Finance':
        return ['BSc Finance', 'BSc Accounting'];
      case 'Marketing':
        return ['BBA Marketing', 'BSc Digital Marketing'];
      case 'Architecture':
        return ['BArch Architecture', 'BA Urban Design'];
      case 'Biology':
        return ['BSc Biology', 'BSc Biomedical Science'];
      case 'Chemistry':
        return ['BSc Chemistry', 'BSc Chemical Engineering'];
      case 'Psychology':
        return ['BA Psychology', 'BSc Cognitive Science'];
      case 'Design':
        return ['BA UX/UI Design', 'BA Visual Communication'];
      case 'Business':
        return ['BBA Business', 'BSc Economics'];
      case 'Medicine':
        return ['MBBS Medicine', 'BSc Nursing'];
      default:
        return ['BA General Studies', 'BSc Liberal Arts'];
    }
  }

  List<String> _subfieldsForField(String field) {
    switch (field) {
      case 'IT':
        return [
          'Software Engineering',
          'Computer Science',
          'Artificial Intelligence',
          'Cybersecurity',
          'Data Science',
          'Web Development',
          'Mobile Development',
          'Cloud Computing',
        ];
      case 'Medicine':
        return [
          'General Medicine',
          'Dentistry',
          'Pharmacy',
          'Nursing',
          'Public Health',
          'Surgery',
          'Pediatrics',
          'Biomedical Science',
        ];
      case 'Business':
        return [
          'Management',
          'Accounting',
          'Finance',
          'International Business',
          'Entrepreneurship',
          'Marketing',
          'Human Resources',
          'Business Analytics',
        ];
      case 'Engineering':
        return [
          'Mechanical Engineering',
          'Electrical Engineering',
          'Civil Engineering',
          'Industrial Engineering',
        ];
      case 'Design':
        return [
          'UI/UX Design',
          'Graphic Design',
          'Product Design',
          'Architecture',
        ];
      case 'Data Science':
        return ['Data Analytics', 'Machine Learning', 'AI'];
      case 'Education':
        return ['Teaching', 'Curriculum Design', 'Educational Leadership'];
      case 'Law':
        return ['International Law', 'Corporate Law', 'Criminal Law'];
      case 'Finance':
        return ['Investment', 'Accounting', 'FinTech'];
      case 'Marketing':
        return ['Digital Marketing', 'Brand Management', 'Analytics'];
      case 'Architecture':
        return ['Urban Design', 'Landscape Architecture'];
      case 'Biology':
        return ['Genetics', 'Biotech', 'Microbiology'];
      case 'Chemistry':
        return ['Analytical Chemistry', 'Chemical Engineering'];
      case 'Psychology':
        return ['Clinical Psychology', 'Cognitive Science'];
      default:
        return const [];
    }
  }

  String _budgetForCountry(String country) {
    final lowered = country.toLowerCase();
    if (lowered.contains('united states') || lowered.contains('united kingdom')) {
      return 'High budget';
    }
    if (lowered.contains('china') || lowered.contains('kazakhstan')) {
      return 'Low budget';
    }
    return 'Medium budget';
  }

  int _popularityForName(String name) {
    int hash = 0;
    for (final unit in name.codeUnits) {
      hash = (hash + unit) % 1000;
    }
    return 60 + (hash % 40);
  }

  String _imageForIndex(int index) {
    const images = [
      'https://images.unsplash.com/photo-1524995997946-a1c2e315a42f',
      'https://images.unsplash.com/photo-1503676260728-1c00da094a0b',
      'https://images.unsplash.com/photo-1523050854058-8df90110c9f1',
      'https://images.unsplash.com/photo-1500530855697-b586d89ba3ee',
      'https://images.unsplash.com/photo-1522202176988-66273c2fd55f',
      'https://images.unsplash.com/photo-1521737604893-d14cc237f11d',
    ];
    return images[index % images.length];
  }
}

extension _StreamStartWith<T> on Stream<T> {
  Stream<T> startWith(T value) async* {
    yield value;
    yield* this;
  }
}

List<UniversityModel> _buildSampleUniversities() {
  return [
    UniversityModel(
      id: 'uni_oxbridge',
      name: 'Oxbridge International University',
      country: 'United Kingdom',
      city: 'Oxford',
      type: 'university',
      field: 'Computer Science',
      level: 'Bachelor',
      imageUrl:
          'https://images.unsplash.com/photo-1524995997946-a1c2e315a42f',
      about:
          'Oxbridge International University blends historic academic excellence with a modern, research-driven approach. Students benefit from hands-on labs, mentorship from global scholars, and direct industry collaboration. The campus is located in a vibrant innovation district with access to tech incubators, career coaching, and global exchange programs. The university supports ambitious international students through dedicated visa guidance and scholarship advisors.',
      programs: [
        'BSc Computer Science',
        'BSc Artificial Intelligence',
        'BSc Data Science',
        'BSc Cybersecurity',
      ],
      tags: ['AI', 'Research', 'Innovation', 'Tech'],
      minGpa: 3.2,
      requirements: 'IELTS 6.0+, CV, motivation letter, recommendation.',
      deadline: '2026-06-30',
      budgetRange: 'High',
      popularity: 92,
      scholarships: [
        ScholarshipModel(
          name: 'Future Innovators Grant',
          coverage: 'Tuition 70% + stipend',
          deadline: '2026-06-30',
          eligibility: 'GPA 3.2+, STEM applicants',
          documentsRequired: ['CV', 'IELTS', 'Recommendation', 'Motivation letter'],
        ),
      ],
    ),
    UniversityModel(
      id: 'uni_maple',
      name: 'Maple Tech University',
      country: 'Canada',
      city: 'Toronto',
      type: 'university',
      field: 'Information Systems',
      level: 'Bachelor',
      imageUrl:
          'https://images.unsplash.com/photo-1503676260728-1c00da094a0b',
      about:
          'Maple Tech University is known for co-op education and strong links with North American employers. The curriculum focuses on product thinking, practical internships, and entrepreneurial leadership. International students are supported with housing services, career fairs, and personalized academic advising.',
      programs: [
        'BSc Information Systems',
        'BSc Software Engineering',
        'BSc Business Analytics',
      ],
      tags: ['Co-op', 'Product', 'Startup', 'Analytics'],
      minGpa: 3.0,
      requirements: 'IELTS 6.0+, CV, motivation letter.',
      deadline: '2026-05-15',
      budgetRange: 'Medium',
      popularity: 85,
      scholarships: [
        ScholarshipModel(
          name: 'Global Talent Scholarship',
          coverage: 'Tuition 50%',
          deadline: '2026-05-15',
          eligibility: 'International applicants, GPA 3.0+',
          documentsRequired: ['CV', 'IELTS', 'Motivation letter'],
        ),
      ],
    ),
    UniversityModel(
      id: 'uni_pacific',
      name: 'Pacific Horizon University',
      country: 'Australia',
      city: 'Sydney',
      type: 'university',
      field: 'Business',
      level: 'Master',
      imageUrl:
          'https://images.unsplash.com/photo-1523050854058-8df90110c9f1',
      about:
          'Pacific Horizon University offers future-focused business education with an emphasis on sustainability and global impact. Students gain access to leadership workshops, consulting projects, and mentorship from business leaders across the APAC region.',
      programs: [
        'MBA Global Leadership',
        'MSc International Business',
        'MSc Sustainability Management',
      ],
      tags: ['Leadership', 'Sustainability', 'Consulting'],
      minGpa: 3.4,
      requirements: 'IELTS 6.5+, CV, 2 recommendations, motivation letter.',
      deadline: '2026-07-10',
      budgetRange: 'High',
      popularity: 78,
      scholarships: [
        ScholarshipModel(
          name: 'Leadership Impact Award',
          coverage: 'Tuition 60% + leadership retreat',
          deadline: '2026-07-10',
          eligibility: 'GPA 3.4+, leadership portfolio',
          documentsRequired: ['CV', 'IELTS', 'Recommendation', 'Motivation letter'],
        ),
      ],
    ),
    UniversityModel(
      id: 'uni_nordic',
      name: 'Nordic Future Institute',
      country: 'Finland',
      city: 'Helsinki',
      type: 'university',
      field: 'Design',
      level: 'Master',
      imageUrl:
          'https://images.unsplash.com/photo-1500530855697-b586d89ba3ee',
      about:
          'Nordic Future Institute combines Scandinavian design, technology, and human-centered innovation. Students explore immersive studio courses, industry partnerships, and experiential learning abroad.',
      programs: [
        'MSc Service Design',
        'MSc Interaction Design',
        'MSc Design Strategy',
      ],
      tags: ['Design', 'UX', 'Innovation'],
      minGpa: 3.1,
      requirements: 'Portfolio, IELTS 6.5+, CV, motivation letter.',
      deadline: '2026-06-01',
      budgetRange: 'Medium',
      popularity: 81,
      scholarships: [
        ScholarshipModel(
          name: 'Nordic Creative Grant',
          coverage: 'Tuition 80%',
          deadline: '2026-06-01',
          eligibility: 'Portfolio + GPA 3.1+',
          documentsRequired: ['CV', 'IELTS', 'Motivation letter'],
        ),
      ],
    ),
    UniversityModel(
      id: 'col_asia_design',
      name: 'Asia Design College',
      country: 'China',
      city: 'Shanghai',
      type: 'college',
      field: 'UX/UI Design',
      level: 'Bachelor',
      imageUrl:
          'https://images.unsplash.com/photo-1522202176988-66273c2fd55f',
      about:
          'Asia Design College focuses on practical UX/UI and digital product design. Students learn through studio projects, real client briefs, and mentorship from product teams.',
      programs: [
        'BA UX/UI Design',
        'BA Visual Communication',
        'BA Digital Media',
      ],
      tags: ['Design', 'UX', 'Innovation'],
      minGpa: 2.8,
      requirements: 'Portfolio, IELTS 5.5+, motivation letter.',
      deadline: '2026-06-20',
      budgetRange: 'Low',
      popularity: 69,
      scholarships: [
        ScholarshipModel(
          name: 'Creative Starter Grant',
          coverage: 'Tuition 40%',
          deadline: '2026-06-20',
          eligibility: 'Portfolio + GPA 2.8+',
          documentsRequired: ['Portfolio', 'IELTS', 'Motivation letter'],
        ),
      ],
    ),
    UniversityModel(
      id: 'intern_global_ux',
      name: 'Global UX Internship Program',
      country: 'Remote',
      city: 'Remote',
      type: 'internship',
      field: 'UX/UI Design',
      level: 'Bachelor',
      imageUrl:
          'https://images.unsplash.com/photo-1521737604893-d14cc237f11d',
      about:
          'A structured internship track for UX/UI students with mentorship, portfolio reviews, and real product tasks.',
      programs: [
        'UX Research',
        'UI Design',
        'Product Design',
      ],
      tags: ['Design', 'UX', 'Tech'],
      minGpa: 0,
      requirements: 'Portfolio, English B1+, basic Figma.',
      deadline: '2026-05-01',
      budgetRange: 'Free',
      popularity: 88,
      scholarships: [],
    ),
  ];
}
