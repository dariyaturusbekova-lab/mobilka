import 'package:flutter/material.dart';

import '../models/university_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/match_service.dart';
import '../theme/app_theme.dart';
import '../widgets/university_card.dart';
import 'details_screen.dart';

class FavoritesScreen extends StatelessWidget {
  final UserModel? user;

  const FavoritesScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final uid = AuthService.instance.currentUid;
    if (uid == null) {
      return const Center(child: Text('Please sign in again.'));
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Favorites',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'Your saved universities and grants',
              style: TextStyle(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: StreamBuilder<List<String>>(
                stream: FirestoreService.instance.favoritesStream(uid),
                builder: (context, favSnapshot) {
                  final favoriteIds = favSnapshot.data ?? [];
                  if (favoriteIds.isEmpty) {
                    return const Center(child: Text('No favorites yet.'));
                  }

                  return StreamBuilder<List<UniversityModel>>(
                    stream: FirestoreService.instance.universitiesStream(),
                    builder: (context, uniSnapshot) {
                      final universities = uniSnapshot.data ?? [];
                      final favorites = universities
                          .where((uni) => favoriteIds.contains(uni.id))
                          .toList();

                      if (favorites.isEmpty) {
                        return const Center(child: Text('No favorites yet.'));
                      }

                      final matcher = MatchService();
                      return ListView.separated(
                        itemCount: favorites.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          final uni = favorites[index];
                          return UniversityCard(
                            university: uni,
                            matchPercent: user == null
                                ? 0
                                : matcher.matchPercent(user!, uni),
                            isFavorite: true,
                            onFavorite: () async {
                              await FirestoreService.instance
                                  .removeFavorite(uid, uni.id);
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
