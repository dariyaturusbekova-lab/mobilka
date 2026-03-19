import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/chip_selector.dart';
import '../widgets/custom_button.dart';
import 'auth_screen.dart';

class ProfileScreen extends StatefulWidget {
  final UserModel? user;

  const ProfileScreen({super.key, required this.user});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _editing = false;
  bool _saving = false;

  late TextEditingController _firstName;
  late TextEditingController _lastName;
  late TextEditingController _age;
  late TextEditingController _city;
  late TextEditingController _gpa;
  late TextEditingController _ielts;

  String _educationLevel = 'Bachelor';
  String _budgetRange = 'Medium budget';
  String _profession = 'IT';
  String _country = 'Any country';
  String _preferredCountry = 'Any country';
  List<String> _specializations = [];
  List<String> _goals = [];
  bool _hasCv = false;
  bool _hasMotivation = false;

  static const List<String> _professionOptions = [
    'IT',
    'Medicine',
    'Business',
    'Engineering',
    'Education',
    'Law',
    'Design',
    'Finance',
    'Marketing',
    'Data Science',
    'Architecture',
    'Biology',
    'Chemistry',
    'Psychology',
  ];

  static const List<String> _educationOptions = [
    'School student',
    'College student',
    'Bachelor',
    'Master',
    'PhD',
  ];

  static const List<String> _budgetOptions = [
    'Fully funded',
    'Low budget',
    'Medium budget',
    'High budget',
  ];

  static const List<String> _goalOptions = [
    'University',
    'College',
    'Internship',
    'Grant',
    'Scholarship',
  ];

  static const List<String> _countryOptions = [
    'Any country',
    'China',
    'USA',
    'UK',
    'Germany',
    'Canada',
    'South Korea',
    'Turkey',
  ];

  static const Map<String, List<String>> _specializationsByProfession = {
    'IT': [
      'Software Engineering',
      'Computer Science',
      'Artificial Intelligence',
      'Cybersecurity',
      'Data Science',
      'Web Development',
      'Mobile Development',
      'UI/UX Design',
      'Cloud Computing',
      'Game Development',
    ],
    'Medicine': [
      'General Medicine',
      'Dentistry',
      'Pharmacy',
      'Nursing',
      'Public Health',
      'Surgery',
      'Pediatrics',
      'Biomedical Science',
    ],
    'Business': [
      'Management',
      'Accounting',
      'Finance',
      'International Business',
      'Entrepreneurship',
      'Marketing',
      'Human Resources',
      'Business Analytics',
    ],
    'Engineering': [
      'Mechanical Engineering',
      'Electrical Engineering',
      'Civil Engineering',
      'Industrial Engineering',
    ],
    'Education': [
      'Teaching',
      'Curriculum Design',
      'Educational Leadership',
    ],
    'Law': [
      'International Law',
      'Corporate Law',
      'Criminal Law',
    ],
    'Design': [
      'UI/UX Design',
      'Graphic Design',
      'Product Design',
      'Architecture',
    ],
    'Finance': [
      'Investment',
      'Accounting',
      'FinTech',
    ],
    'Marketing': [
      'Digital Marketing',
      'Brand Management',
      'Analytics',
    ],
    'Data Science': [
      'Data Analytics',
      'Machine Learning',
      'AI',
    ],
    'Architecture': [
      'Urban Design',
      'Landscape Architecture',
    ],
    'Biology': [
      'Genetics',
      'Biotech',
      'Microbiology',
    ],
    'Chemistry': [
      'Analytical Chemistry',
      'Chemical Engineering',
    ],
    'Psychology': [
      'Clinical Psychology',
      'Cognitive Science',
    ],
  };

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    _firstName = TextEditingController(text: user?.firstName ?? '');
    _lastName = TextEditingController(text: user?.lastName ?? '');
    _age = TextEditingController(text: user?.age.toString() ?? '');
    _city = TextEditingController(text: user?.city ?? '');
    _gpa = TextEditingController(text: user?.gpa.toString() ?? '');
    _ielts = TextEditingController(text: user?.ieltsScore.toString() ?? '');

    _educationLevel =
        _educationOptions.contains(user?.educationLevel)
            ? user?.educationLevel ?? 'Bachelor'
            : 'Bachelor';
    _budgetRange =
        _budgetOptions.contains(user?.budgetRange)
            ? user?.budgetRange ?? 'Medium budget'
            : 'Medium budget';
    _profession =
        _professionOptions.contains(user?.fieldOfStudy)
            ? user?.fieldOfStudy ?? 'IT'
            : (_professionOptions.contains(user?.desiredProfession)
                ? user?.desiredProfession ?? 'IT'
                : 'IT');
    _country =
        _countryOptions.contains(user?.country)
            ? user?.country ?? 'Any country'
            : 'Any country';
    _preferredCountry =
        _countryOptions.contains(user?.preferredCountry)
            ? user?.preferredCountry ?? 'Any country'
            : 'Any country';

    _specializations = (user?.interests ?? [])
        .where(
          (value) =>
              _specializationsByProfession[_profession]?.contains(value) ??
              false,
        )
        .toList();

    _goals = [
      if (user?.goalUniversities ?? false) 'University',
      if (user?.goalColleges ?? false) 'College',
      if (user?.goalInternships ?? false) 'Internship',
      if (user?.goalGrants ?? false) 'Grant',
      if (user?.goalScholarships ?? false) 'Scholarship',
    ];
    _hasCv = user?.hasCv ?? false;
    _hasMotivation = user?.hasMotivationLetter ?? false;
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _age.dispose();
    _city.dispose();
    _gpa.dispose();
    _ielts.dispose();
    super.dispose();
  }

  void _enableEditing() {
    if (_saving || _editing) return;
    setState(() => _editing = true);
  }

  Future<void> _save() async {
    final uid = AuthService.instance.currentUid;
    if (uid == null) return;
    if (!_validateProfile()) return;
    setState(() => _saving = true);
    try {
      final updated = UserModel(
        uid: uid,
        email: AuthService.instance.currentEmail ?? '',
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        age: int.tryParse(_age.text.trim()) ?? 0,
        country: _country,
        city: _city.text.trim(),
        budgetRange: _budgetRange,
        educationLevel: _educationLevel,
        gpa: double.tryParse(_gpa.text.trim()) ?? 0,
        fieldOfStudy: _profession,
        desiredProfession: _profession,
        preferredCountry: _preferredCountry,
        interests: _specializations,
        goalGrants: _goals.contains('Grant'),
        goalScholarships: _goals.contains('Scholarship'),
        goalInternships: _goals.contains('Internship'),
        goalUniversities: _goals.contains('University'),
        goalColleges: _goals.contains('College'),
        ieltsScore: double.tryParse(_ielts.text.trim()) ?? 0,
        hasCv: _hasCv,
        hasMotivationLetter: _hasMotivation,
      );

      await FirestoreService.instance.updateUser(updated);
      if (!mounted) return;
      setState(() => _editing = false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  bool _validateProfile() {
    if (_firstName.text.trim().isEmpty ||
        _lastName.text.trim().isEmpty ||
        _age.text.trim().isEmpty ||
        _country.isEmpty ||
        _city.text.trim().isEmpty) {
      _showError('Please заполните обязательные поля.');
      return false;
    }
    final age = int.tryParse(_age.text.trim()) ?? 0;
    if (age <= 0) {
      _showError('Введите корректный возраст.');
      return false;
    }
    if (_goals.isEmpty) {
      _showError('Выберите хотя бы одну цель.');
      return false;
    }
    if (_profession.isEmpty) {
      _showError('Выберите профессию или направление.');
      return false;
    }
    if (_specializations.isEmpty) {
      _showError('Выберите хотя бы одну специализацию.');
      return false;
    }
    return true;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.user == null) {
      return const Center(child: Text('Profile loading...'));
    }

    final email = FirebaseAuth.instance.currentUser?.email ?? 'Нет email';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Profile',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                TextButton(
                  onPressed: _saving
                      ? null
                      : () => setState(() => _editing = !_editing),
                  child: Text(_editing ? 'Cancel' : 'Edit'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Your onboarding details and preferences',
              style: TextStyle(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    height: 44,
                    width: 44,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.mail_outline,
                        color: AppTheme.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Email',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          email,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _section('Personal', [
              _textField('First name', _firstName),
              _textField('Last name', _lastName),
              _textField('Age', _age, keyboard: TextInputType.number),
              _dropdownField(
                label: 'Country',
                value: _country,
                items: _countryOptions,
                onChanged: (value) => setState(() => _country = value),
              ),
              _textField('City', _city),
            ]),
            _section('Education', [
              _dropdownField(
                label: 'Education level',
                value: _educationLevel,
                items: _educationOptions,
                onChanged: (value) => setState(() => _educationLevel = value),
              ),
              _textField('GPA', _gpa, keyboard: TextInputType.number),
              _dropdownField(
                label: 'Budget',
                value: _budgetRange,
                items: _budgetOptions,
                onChanged: (value) => setState(() => _budgetRange = value),
              ),
              _dropdownField(
                label: 'Profession / Direction',
                value: _profession,
                items: _professionOptions,
                onChanged: (value) => setState(() {
                  _profession = value;
                  final available =
                      _specializationsByProfession[_profession] ?? [];
                  _specializations = _specializations
                      .where(available.contains)
                      .toList();
                }),
              ),
              _dropdownField(
                label: 'Study country',
                value: _preferredCountry,
                items: _countryOptions,
                onChanged: (value) => setState(() => _preferredCountry = value),
              ),
            ]),
            _section('Specializations', [
              ChipSelector(
                options:
                    _specializationsByProfession[_profession] ?? const [],
                selected: _specializations,
                onChanged: (value) {
                  if (!_editing) _enableEditing();
                  setState(() => _specializations = value);
                },
              ),
            ]),
            _section('Goals', [
              ChipSelector(
                options: _goalOptions,
                selected: _goals,
                onChanged: (value) {
                  if (!_editing) _enableEditing();
                  setState(() => _goals = value);
                },
              ),
            ]),
            _section('Documents', [
              _textField('IELTS score', _ielts,
                  keyboard: TextInputType.number),
              _switchTile('CV ready', _hasCv,
                  (value) => setState(() => _hasCv = value)),
              _switchTile('Motivation letter ready', _hasMotivation,
                  (value) => setState(() => _hasMotivation = value)),
            ]),
            const SizedBox(height: 16),
            if (_editing)
              CustomButton(
                label: 'Save changes',
                loading: _saving,
                onPressed: _saving ? null : _save,
              ),
            const SizedBox(height: 12),
            CustomButton(
              label: 'Logout',
              outlined: true,
              onPressed: () async {
                final navigator = Navigator.of(context);
                await AuthService.instance.signOut();
                if (!mounted) return;
                navigator.pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                  (route) => false,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        ...children,
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _textField(String hint, TextEditingController controller,
      {TextInputType keyboard = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        readOnly: !_editing,
        onTap: _enableEditing,
        keyboardType: keyboard,
        decoration: InputDecoration(hintText: hint),
      ),
    );
  }

  Widget _dropdownField({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        items: items
            .map(
              (item) => DropdownMenuItem(
                value: item,
                child: Text(item),
              ),
            )
            .toList(),
        onChanged: (next) {
          if (next == null) return;
          if (!_editing) _enableEditing();
          onChanged(next);
        },
        decoration: InputDecoration(hintText: label),
      ),
    );
  }

  Widget _switchTile(
      String title, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      value: value,
      onChanged: (next) {
        if (!_editing) _enableEditing();
        onChanged(next);
      },
      title: Text(title),
    );
  }
}
