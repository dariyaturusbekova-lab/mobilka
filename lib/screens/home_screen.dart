import 'package:flutter/material.dart';

import '../models/university_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/match_service.dart';
import '../theme/app_theme.dart';
import '../widgets/shimmer.dart';
import '../widgets/university_image.dart';
import 'details_screen.dart';
import 'favorites_screen.dart';
import 'profile_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  UserModel? _user;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final uid = AuthService.instance.currentUid;
    if (uid == null) {
      if (!mounted) return;
      setState(() => _loading = false);
      return;
    }

    try {
      await FirestoreService.instance.ensureSampleUniversities();
      final user = await FirestoreService.instance.getUser(uid);
      if (!mounted) return;
      setState(() {
        _user = user;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _HomeRecommendations(user: _user),
          SearchScreen(user: _user),
          FavoritesScreen(user: _user),
          ProfileScreen(user: _user),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          selectedItemColor: AppTheme.primary,
          unselectedItemColor: AppTheme.textMuted,
          showUnselectedLabels: true,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
            BottomNavigationBarItem(
                icon: Icon(Icons.favorite), label: 'Favorites'),
            BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}

class _HomeRecommendations extends StatefulWidget {
  final UserModel? user;

  const _HomeRecommendations({required this.user});

  @override
  State<_HomeRecommendations> createState() => _HomeRecommendationsState();
}

class _HomeRecommendationsState extends State<_HomeRecommendations> {
  static const int _pageSize = 6;
  String _typeFilter = 'all';
  String _countryFilter = 'all';
  String _budgetFilter = 'all';
  String _sortBy = 'relevance';
  int _visibleCount = _pageSize;
  bool _loadingMore = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 220 &&
        !_loadingMore) {
      setState(() {
        _loadingMore = true;
        _visibleCount += _pageSize;
      });
      Future.delayed(const Duration(milliseconds: 120), () {
        if (!mounted) return;
        setState(() => _loadingMore = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = AuthService.instance.currentUid;
    if (uid == null) {
      return const Center(child: Text('No user data yet.'));
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: StreamBuilder<UserModel?>(
          stream: FirestoreService.instance.userStream(uid),
          initialData: widget.user,
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final user = userSnapshot.data ?? widget.user;
            if (user == null) {
              return const Center(child: Text('No user data yet.'));
            }

            return StreamBuilder<List<UniversityModel>>(
              stream: FirestoreService.instance.universitiesStream(),
              initialData: const [],
              builder: (context, snapshot) {
                final universities = snapshot.data ?? [];
                if (universities.isEmpty) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const _ShimmerList();
                  }
                  return const Center(child: Text('No universities yet.'));
                }

                final matcher = MatchService();
                final relevant = universities
                    .where((uni) => matcher.isRelevant(user, uni))
                    .toList();
                final scored = relevant
                    .map((uni) => _MatchItem(
                          university: uni,
                          match: matcher.matchPercent(user, uni),
                        ))
                    .toList();

                final filtered = _applyFilters(scored, user);
                final sorted = _applySorting(filtered);

                const strongThreshold = 70.0;
                final strongMatches = sorted
                    .where((item) => item.match >= strongThreshold)
                    .toList();
                final visible = strongMatches.isNotEmpty
                    ? strongMatches
                    : sorted.take(10).toList();
                final hasMore = _visibleCount < visible.length;

                return StreamBuilder<List<String>>(
                  stream: FirestoreService.instance.favoritesStream(uid),
                  builder: (context, favSnapshot) {
                    final favorites = favSnapshot.data ?? [];
                    final header = <Widget>[
                      _ProfileHeader(user: user),
                      const SizedBox(height: 16),
                      _GoalStrip(user: user),
                      const SizedBox(height: 16),
                      _FilterBar(
                        typeValue: _typeFilter,
                        countryValue: _countryFilter,
                        budgetValue: _budgetFilter,
                        sortValue: _sortBy,
                        countries: _buildCountryOptions(universities),
                        onTypeChanged: (value) => setState(() {
                          _typeFilter = value;
                          _visibleCount = _pageSize;
                        }),
                        onCountryChanged: (value) => setState(() {
                          _countryFilter = value;
                          _visibleCount = _pageSize;
                        }),
                        onBudgetChanged: (value) => setState(() {
                          _budgetFilter = value;
                          _visibleCount = _pageSize;
                        }),
                        onSortChanged: (value) => setState(() {
                          _sortBy = value;
                          _visibleCount = _pageSize;
                        }),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Best matches for you',
                        style:
                            TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      if (strongMatches.isEmpty && visible.isNotEmpty)
                        const _SimilarHint(),
                      if (visible.isEmpty)
                        _EmptyState(
                          hasAny: universities.isNotEmpty,
                          hint: _buildEmptyHint(user),
                        ),
                    ];

                    final items = visible.take(_visibleCount).toList();
                    return ListView.builder(
                      controller: _scrollController,
                      key: PageStorageKey(
                          '${_typeFilter}_${_countryFilter}_${_budgetFilter}_${_sortBy}_${userSnapshot.data?.uid ?? ''}'),
                      itemCount: header.length +
                          items.length +
                          (hasMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index < header.length) {
                          return header[index];
                        }
                        final itemIndex = index - header.length;
                        if (itemIndex >= items.length) {
                          return const Padding(
                            padding: EdgeInsets.only(bottom: 24),
                            child: Center(
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }
                        final item = items[itemIndex];
                        final isFav = favorites.contains(item.university.id);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _UniversityMatchCard(
                            university: item.university,
                            matchPercent: item.match,
                            isFavorite: isFav,
                            onFavorite: () async {
                              if (isFav) {
                                await FirestoreService.instance
                                    .removeFavorite(uid, item.university.id);
                              } else {
                                await FirestoreService.instance
                                    .addFavorite(uid, item.university.id);
                              }
                            },
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => DetailsScreen(
                                    university: item.university,
                                    matchPercent: item.match,
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  List<_MatchItem> _applyFilters(List<_MatchItem> items, UserModel user) {
    return items.where((item) {
      if (_typeFilter != 'all' && item.university.type != _typeFilter) {
        return false;
      }
      if (_countryFilter != 'all' &&
          item.university.country != _countryFilter) {
        return false;
      }
      if (_budgetFilter != 'all' &&
          _normalizeBudget(item.university.budgetRange) !=
              _normalizeBudget(_budgetFilter)) {
        return false;
      }

      // Goals alignment: show only relevant types when goals set.
      final wantsIntern = user.goalInternships;
      final wantsCollege = user.goalColleges;
      final wantsUniversity =
          user.goalUniversities || user.goalGrants || user.goalScholarships;
      if (wantsIntern || wantsCollege || wantsUniversity) {
        final isGrantMatch =
            (user.goalGrants || user.goalScholarships) &&
                item.university.scholarships.isNotEmpty;
        final isUniversityMatch =
            item.university.type == 'university' || isGrantMatch;
        if (item.university.type == 'internship' && wantsIntern) {
          return true;
        }
        if (item.university.type == 'college' && wantsCollege) {
          return true;
        }
        if (isUniversityMatch && wantsUniversity) {
          return true;
        }
        return false;
      }

      return true;
    }).toList();
  }

  List<_MatchItem> _applySorting(List<_MatchItem> items) {
    final sorted = [...items];
    if (_sortBy == 'deadline') {
      sorted.sort((a, b) {
        final aDate = _parseDate(a.university.deadline);
        final bDate = _parseDate(b.university.deadline);
        if (aDate == null && bDate == null) return 0;
        if (aDate == null) return 1;
        if (bDate == null) return -1;
        return aDate.compareTo(bDate);
      });
      return sorted;
    }
    if (_sortBy == 'popularity') {
      sorted.sort((a, b) =>
          b.university.popularity.compareTo(a.university.popularity));
      return sorted;
    }
    sorted.sort((a, b) => b.match.compareTo(a.match));
    return sorted;
  }

  DateTime? _parseDate(String value) {
    if (value.trim().isEmpty) return null;
    try {
      return DateTime.parse(value);
    } catch (_) {
      return null;
    }
  }

  List<String> _buildCountryOptions(List<UniversityModel> universities) {
    final set = universities.map((e) => e.country).toSet().toList()..sort();
    return ['all', ...set];
  }

  String _normalizeBudget(String value) {
    switch (value.trim().toLowerCase()) {
      case 'free':
        return 'Fully funded';
      case 'low':
        return 'Low budget';
      case 'medium':
        return 'Medium budget';
      case 'high':
        return 'High budget';
      default:
        return value;
    }
  }

  String _buildEmptyHint(UserModel user) {
    final missing = <String>[];
    if (user.desiredProfession.trim().isEmpty &&
        user.fieldOfStudy.trim().isEmpty) {
      missing.add('profession or field');
    }
    if (user.interests.isEmpty) missing.add('specializations');
    if (user.preferredCountry.trim().isEmpty && user.country.trim().isEmpty) {
      missing.add('country');
    }
    if (user.budgetRange.trim().isEmpty) missing.add('budget');
    if (!user.goalUniversities &&
        !user.goalColleges &&
        !user.goalInternships &&
        !user.goalGrants &&
        !user.goalScholarships) {
      missing.add('goal');
    }
    if (missing.isEmpty) {
      return 'Try adjusting your goals, country, or interests to see more options.';
    }
    return 'Add ${missing.join(', ')} to get more accurate matches.';
  }
}

class _ProfileHeader extends StatelessWidget {
  final UserModel user;

  const _ProfileHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppTheme.heroGradient,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.outline),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
            child: Text(
              user.firstName.isNotEmpty ? user.firstName[0] : 'U',
              style: const TextStyle(
                color: AppTheme.primary,
                fontWeight: FontWeight.w700,
                fontSize: 20,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hi, ${user.firstName}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${user.desiredProfession} · ${user.educationLevel}',
                  style: const TextStyle(color: AppTheme.textMuted),
                ),
                const SizedBox(height: 6),
                Text(
                  'We matched universities based on your profile.',
                  style: const TextStyle(color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalStrip extends StatelessWidget {
  final UserModel user;

  const _GoalStrip({required this.user});

  @override
  Widget build(BuildContext context) {
    final goals = <String>[];
    if (user.goalGrants) goals.add('Grants');
    if (user.goalScholarships) goals.add('Scholarships');
    if (user.goalInternships) goals.add('Internships');
    if (user.goalUniversities) goals.add('Universities');
    if (user.goalColleges) goals.add('Colleges');
    if (goals.isEmpty) goals.add('Personalized');

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _Pill(
            label:
                user.preferredCountry.isEmpty ? 'Global' : user.preferredCountry),
        _Pill(label: user.city.isEmpty ? 'Your city' : user.city),
        _Pill(label: user.fieldOfStudy.isEmpty ? 'Your field' : user.fieldOfStudy),
        _Pill(label: user.budgetRange.isEmpty ? 'Budget' : user.budgetRange),
        ...goals.map((goal) => _Pill(label: goal)),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;

  const _Pill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.outline),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppTheme.textMuted,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _UniversityMatchCard extends StatelessWidget {
  final UniversityModel university;
  final double matchPercent;
  final VoidCallback onTap;
  final VoidCallback? onFavorite;
  final bool isFavorite;

  const _UniversityMatchCard({
    required this.university,
    required this.matchPercent,
    required this.onTap,
    this.onFavorite,
    this.isFavorite = false,
  });

  String _shortAbout(String text) {
    final cleaned = text.replaceAll('\n', ' ').trim();
    if (cleaned.length <= 140) return cleaned;
    return '${cleaned.substring(0, 137)}...';
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = university.imageUrl.trim().isEmpty
        ? AppTheme.fallbackUniversityImage
        : university.imageUrl;
    final specialization = university.subfields.isNotEmpty
        ? university.subfields.first
        : university.field;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(22),
              ),
              child: UniversityImage(imageUrl: imageUrl, height: 170),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          university.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: onFavorite,
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: AppTheme.surface,
                          child: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite
                                ? Colors.pinkAccent
                                : AppTheme.textMuted,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 16, color: AppTheme.textMuted),
                      const SizedBox(width: 4),
                      Text(
                        '${university.country}${university.city.isEmpty ? '' : ', ${university.city}'}',
                        style: const TextStyle(color: AppTheme.textMuted),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '${matchPercent.toStringAsFixed(0)}% match',
                          style: const TextStyle(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _shortAbout(university.about),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      height: 1.4,
                    ),
                  ),
                  if (specialization.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Specialization: $specialization',
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _TypePill(label: university.type),
                      if (university.budgetRange.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _TypePill(label: university.budgetRange),
                      ],
                      if (university.deadline.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _TypePill(label: 'Deadline ${university.deadline}'),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  final String label;

  const _TypePill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppTheme.primary,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final String typeValue;
  final String countryValue;
  final String budgetValue;
  final String sortValue;
  final List<String> countries;
  final ValueChanged<String> onTypeChanged;
  final ValueChanged<String> onCountryChanged;
  final ValueChanged<String> onBudgetChanged;
  final ValueChanged<String> onSortChanged;

  const _FilterBar({
    required this.typeValue,
    required this.countryValue,
    required this.budgetValue,
    required this.sortValue,
    required this.countries,
    required this.onTypeChanged,
    required this.onCountryChanged,
    required this.onBudgetChanged,
    required this.onSortChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _FilterChip(
              label: 'All',
              selected: typeValue == 'all',
              onTap: () => onTypeChanged('all'),
            ),
            _FilterChip(
              label: 'Universities',
              selected: typeValue == 'university',
              onTap: () => onTypeChanged('university'),
            ),
            _FilterChip(
              label: 'Colleges',
              selected: typeValue == 'college',
              onTap: () => onTypeChanged('college'),
            ),
            _FilterChip(
              label: 'Internships',
              selected: typeValue == 'internship',
              onTap: () => onTypeChanged('internship'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _SelectField(
                label: 'Country',
                value: countryValue,
                options: countries,
                onChanged: onCountryChanged,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SelectField(
                label: 'Budget',
                value: budgetValue,
                options: const [
                  'all',
                  'Fully funded',
                  'Low budget',
                  'Medium budget',
                  'High budget'
                ],
                onChanged: onBudgetChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _SelectField(
          label: 'Sort by',
          value: sortValue,
          options: const ['relevance', 'deadline', 'popularity'],
          onChanged: onSortChanged,
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.primary.withValues(alpha: 0.12)
              : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppTheme.primary : AppTheme.outline,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppTheme.primary : AppTheme.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _SelectField extends StatelessWidget {
  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  const _SelectField({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          items: options
              .map(
                (option) => DropdownMenuItem(
                  value: option,
                  child: Text(
                    option == 'all'
                        ? 'All'
                        : option[0].toUpperCase() + option.substring(1),
                  ),
                ),
              )
              .toList(),
          onChanged: (next) {
            if (next == null) return;
            onChanged(next);
          },
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool hasAny;
  final String hint;

  const _EmptyState({
    required this.hasAny,
    required this.hint,
  });

  @override
  Widget build(BuildContext context) {
    if (!hasAny) {
      return const Text('No data available yet.');
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'No exact matches yet',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            hint,
            style: const TextStyle(color: AppTheme.textMuted),
          ),
          const SizedBox(height: 10),
          Text(
            'Tip: update your profile to unlock more recommendations.',
            style: const TextStyle(color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }
}

class _ShimmerList extends StatelessWidget {
  const _ShimmerList();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      children: const [
        ShimmerBox(height: 120, radius: 22),
        SizedBox(height: 16),
        ShimmerBox(height: 80, radius: 22),
        SizedBox(height: 16),
        ShimmerBox(height: 260, radius: 22),
        SizedBox(height: 16),
        ShimmerBox(height: 260, radius: 22),
      ],
    );
  }
}

class _SimilarHint extends StatelessWidget {
  const _SimilarHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Text(
        'Not enough exact matches — showing similar options.',
        style: TextStyle(color: AppTheme.textMuted),
      ),
    );
  }
}

class _MatchItem {
  final UniversityModel university;
  final double match;

  _MatchItem({required this.university, required this.match});
}
