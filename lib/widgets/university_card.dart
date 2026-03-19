import 'package:flutter/material.dart';

import '../models/university_model.dart';
import '../theme/app_theme.dart';
import 'university_image.dart';

class UniversityCard extends StatelessWidget {
  final UniversityModel university;
  final double matchPercent;
  final VoidCallback onTap;
  final VoidCallback? onFavorite;
  final bool isFavorite;

  const UniversityCard({
    super.key,
    required this.university,
    required this.matchPercent,
    required this.onTap,
    this.onFavorite,
    this.isFavorite = false,
  });

  String _shortAbout(String text) {
    final cleaned = text.replaceAll('\n', ' ').trim();
    if (cleaned.length <= 120) return cleaned;
    return '${cleaned.substring(0, 117)}...';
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
      borderRadius: BorderRadius.circular(20),
      child: Ink(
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              child: Stack(
                children: [
                  UniversityImage(imageUrl: imageUrl, height: 170),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onFavorite,
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.white.withValues(alpha: 0.9),
                        child: Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: isFavorite
                              ? Colors.pinkAccent
                              : AppTheme.textMuted,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    university.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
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
                        padding:
                            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.1),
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
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _TagPill(label: university.type),
                      if (university.budgetRange.isNotEmpty)
                        _TagPill(label: university.budgetRange),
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

class _TagPill extends StatelessWidget {
  final String label;

  const _TagPill({required this.label});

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
