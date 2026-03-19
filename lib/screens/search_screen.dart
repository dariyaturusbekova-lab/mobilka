import 'package:flutter/material.dart';

import '../models/university_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/university_card.dart';
import 'details_screen.dart';

class SearchScreen extends StatefulWidget {
  final UserModel? user;

  const SearchScreen({super.key, required this.user});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Search',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'Find universities by name or country',
              style: TextStyle(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Type a university or country',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => _query = value.trim()),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: StreamBuilder<List<UniversityModel>>(
                stream: FirestoreService.instance.universitiesStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final universities = snapshot.data ?? [];
                  if (universities.isEmpty) {
                    return const Center(child: Text('No universities found.'));
                  }

                  final filtered = universities.where((uni) {
                    final query = _query.toLowerCase();
                    return uni.name.toLowerCase().contains(query) ||
                        uni.country.toLowerCase().contains(query) ||
                        uni.programs.any(
                            (program) => program.toLowerCase().contains(query)) ||
                        uni.field.toLowerCase().contains(query) ||
                        uni.tags.any((tag) => tag.toLowerCase().contains(query));
                  }).toList();

                  return StreamBuilder<List<String>>(
                    stream: AuthService.instance.currentUid == null
                        ? const Stream.empty()
                        : FirestoreService.instance
                            .favoritesStream(AuthService.instance.currentUid!),
                    builder: (context, favSnapshot) {
                      final favorites = favSnapshot.data ?? [];
                      if (filtered.isEmpty) {
                        return const Center(
                            child: Text('Nothing found. Try another search.'));
                      }
                      return ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          final uni = filtered[index];
                          final isFav = favorites.contains(uni.id);
                          return UniversityCard(
                            university: uni,
                            matchPercent: 0,
                            isFavorite: isFav,
                            onFavorite: () async {
                              final uid = AuthService.instance.currentUid;
                              if (uid == null) return;
                              if (isFav) {
                                await FirestoreService.instance
                                    .removeFavorite(uid, uni.id);
                              } else {
                                await FirestoreService.instance
                                    .addFavorite(uid, uni.id);
                              }
                            },
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => DetailsScreen(
                                    university: uni,
                                    matchPercent: 0,
                                  ),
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
          ],
        ),
      ),
    );
  }
}
