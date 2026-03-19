import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/chip_selector.dart';
import '../widgets/custom_button.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _step = 0;
  bool _saving = false;

  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _ageController = TextEditingController();
  final _country = TextEditingController();
  final _city = TextEditingController();
  String _budgetRange = 'Medium';

  String _educationLevel = 'Bachelor';
  final _gpaController = TextEditingController();
  final _fieldOfStudy = TextEditingController();

  final _desiredProfession = TextEditingController();
  final _preferredCountry = TextEditingController();

  List<String> _interests = [];

  bool _goalGrants = true;
  bool _goalScholarships = true;
  bool _goalInternships = false;
  bool _goalUniversities = true;
  bool _goalColleges = false;

  final _ieltsController = TextEditingController();
  bool _hasCv = false;
  bool _hasMotivation = false;

  @override
  void dispose() {
    _pageController.dispose();
    _firstName.dispose();
    _lastName.dispose();
    _ageController.dispose();
    _country.dispose();
    _city.dispose();
    _gpaController.dispose();
    _fieldOfStudy.dispose();
    _desiredProfession.dispose();
    _preferredCountry.dispose();
    _ieltsController.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (!_validateStep()) return;
    if (_step < 5) {
      setState(() => _step += 1);
      await _pageController.animateToPage(
        _step,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      await _submit();
    }
  }

  Future<void> _back() async {
    if (_step > 0) {
      setState(() => _step -= 1);
      await _pageController.animateToPage(
        _step,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _submit() async {
    if (!_validateAll()) return;
    final uid = AuthService.instance.currentUid;
    if (uid == null) return;
    setState(() => _saving = true);

    try {
      final user = UserModel(
        uid: uid,
        email: AuthService.instance.currentEmail ?? '',
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        age: int.tryParse(_ageController.text.trim()) ?? 0,
        country: _country.text.trim(),
        city: _city.text.trim(),
        budgetRange: _budgetRange,
        educationLevel: _educationLevel,
        gpa: double.tryParse(_gpaController.text.trim()) ?? 0,
        fieldOfStudy: _fieldOfStudy.text.trim(),
        desiredProfession: _desiredProfession.text.trim(),
        preferredCountry: _preferredCountry.text.trim(),
        interests: _interests,
        goalGrants: _goalGrants,
        goalScholarships: _goalScholarships,
        goalInternships: _goalInternships,
        goalUniversities: _goalUniversities,
        goalColleges: _goalColleges,
        ieltsScore: double.tryParse(_ieltsController.text.trim()) ?? 0,
        hasCv: _hasCv,
        hasMotivationLetter: _hasMotivation,
      );

      await FirestoreService.instance.saveUser(user);

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  bool _validateStep() {
    switch (_step) {
      case 0:
        return _requireFields([
          _firstName.text,
          _lastName.text,
          _ageController.text,
          _country.text,
          _city.text,
        ], 'Please fill in your name, age, country, and city.');
      case 1:
        return _requireFields([
          _educationLevel,
          _fieldOfStudy.text,
        ], 'Please fill in education level and field of study.');
      case 2:
        return _requireFields([
          _desiredProfession.text,
          _preferredCountry.text,
        ], 'Please fill in profession and preferred country.');
      case 3:
        if (_interests.isEmpty) {
          _showError('Please select at least one interest.');
          return false;
        }
        return true;
      case 4:
    if (!(_goalGrants ||
        _goalScholarships ||
        _goalInternships ||
        _goalUniversities ||
        _goalColleges)) {
      _showError('Please select at least one goal.');
      return false;
    }
        return true;
      default:
        return true;
    }
  }

  bool _validateAll() {
    if (!_validateStep()) return false;
    final age = int.tryParse(_ageController.text.trim()) ?? 0;
    if (age <= 0) {
      _showError('Please enter a valid age.');
      return false;
    }
    if (_firstName.text.trim().isEmpty ||
        _lastName.text.trim().isEmpty ||
        _country.text.trim().isEmpty ||
        _city.text.trim().isEmpty ||
        _budgetRange.trim().isEmpty) {
      _showError('Please complete your basic information.');
      return false;
    }
    return true;
  }

  bool _requireFields(List<String> values, String message) {
    final hasEmpty = values.any((value) => value.trim().isEmpty);
    if (hasEmpty) {
      _showError(message);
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Profile'),
        leading: _step > 0
            ? IconButton(onPressed: _back, icon: const Icon(Icons.arrow_back))
            : null,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: List.generate(6, (index) {
                  final isActive = index <= _step;
                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.only(right: index == 5 ? 0 : 6),
                      height: 6,
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppTheme.primary
                            : AppTheme.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  );
                }),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _stepOne(),
                  _stepTwo(),
                  _stepThree(),
                  _stepFour(),
                  _stepFive(),
                  _stepSix(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: CustomButton(
                label: _step == 5 ? 'Finish & Save' : 'Next',
                loading: _saving,
                onPressed: _saving ? null : _next,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(subtitle, style: const TextStyle(color: AppTheme.textMuted)),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _stepOne() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Step 1', 'Tell us about your basics.'),
          TextField(
            controller: _firstName,
            decoration: const InputDecoration(hintText: 'First Name'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _lastName,
            decoration: const InputDecoration(hintText: 'Last Name'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _ageController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: 'Age'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _country,
            decoration: const InputDecoration(hintText: 'Country'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _city,
            decoration: const InputDecoration(hintText: 'City'),
          ),
        ],
      ),
    );
  }

  Widget _stepTwo() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Step 2', 'Education & academic performance.'),
          DropdownButtonFormField<String>(
            initialValue: _educationLevel,
            items: const [
              DropdownMenuItem(value: 'Bachelor', child: Text('Bachelor')),
              DropdownMenuItem(value: 'Master', child: Text('Master')),
              DropdownMenuItem(value: 'PhD', child: Text('PhD')),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _educationLevel = value);
            },
            decoration: const InputDecoration(hintText: 'Education Level'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _gpaController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: 'GPA (e.g., 3.4)'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _fieldOfStudy,
            decoration: const InputDecoration(hintText: 'Field of Study'),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _budgetRange,
            items: const [
              DropdownMenuItem(value: 'Free', child: Text('Free')),
              DropdownMenuItem(value: 'Low', child: Text('Low')),
              DropdownMenuItem(value: 'Medium', child: Text('Medium')),
              DropdownMenuItem(value: 'High', child: Text('High')),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _budgetRange = value);
            },
            decoration: const InputDecoration(hintText: 'Budget'),
          ),
        ],
      ),
    );
  }

  Widget _stepThree() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Step 3', 'Career direction & location preference.'),
          TextField(
            controller: _desiredProfession,
            decoration: const InputDecoration(hintText: 'Desired Profession'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _preferredCountry,
            decoration: const InputDecoration(hintText: 'Preferred Country'),
          ),
        ],
      ),
    );
  }

  Widget _stepFour() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Step 4', 'Choose your interests.'),
          ChipSelector(
            options: const [
              'AI',
              'Research',
              'Startup',
              'Analytics',
              'Design',
              'Leadership',
              'Sustainability',
              'Tech',
              'Innovation',
              'UX',
            ],
            selected: _interests,
            onChanged: (value) => setState(() => _interests = value),
          ),
        ],
      ),
    );
  }

  Widget _stepFive() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Step 5', 'What are your goals?'),
          SwitchListTile(
            value: _goalGrants,
            onChanged: (value) => setState(() => _goalGrants = value),
            title: const Text('Grants'),
          ),
          SwitchListTile(
            value: _goalScholarships,
            onChanged: (value) => setState(() => _goalScholarships = value),
            title: const Text('Scholarships'),
          ),
          SwitchListTile(
            value: _goalInternships,
            onChanged: (value) => setState(() => _goalInternships = value),
            title: const Text('Internships'),
          ),
          SwitchListTile(
            value: _goalUniversities,
            onChanged: (value) => setState(() => _goalUniversities = value),
            title: const Text('Universities'),
          ),
          SwitchListTile(
            value: _goalColleges,
            onChanged: (value) => setState(() => _goalColleges = value),
            title: const Text('Colleges'),
          ),
        ],
      ),
    );
  }

  Widget _stepSix() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Step 6', 'Documents & language readiness.'),
          TextField(
            controller: _ieltsController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: 'IELTS score'),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            value: _hasCv,
            onChanged: (value) => setState(() => _hasCv = value),
            title: const Text('CV ready'),
          ),
          SwitchListTile(
            value: _hasMotivation,
            onChanged: (value) => setState(() => _hasMotivation = value),
            title: const Text('Motivation letter ready'),
          ),
        ],
      ),
    );
  }
}
