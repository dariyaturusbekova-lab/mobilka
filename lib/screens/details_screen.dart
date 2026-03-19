import 'package:flutter/material.dart';

import '../models/university_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/university_image.dart';

class DetailsScreen extends StatefulWidget {
  final UniversityModel university;
  final double matchPercent;

  const DetailsScreen({
    super.key,
    required this.university,
    required this.matchPercent,
  });

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  @override
  Widget build(BuildContext context) {
    final imageUrl = widget.university.imageUrl.trim().isEmpty
        ? AppTheme.fallbackUniversityImage
        : widget.university.imageUrl;
    final uid = AuthService.instance.currentUid;
    return Scaffold(
      appBar: AppBar(
        title: const Text('University Details'),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                UniversityImage(imageUrl: imageUrl, height: 220),
                Positioned(
                  bottom: 16,
                  left: 16,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${widget.matchPercent.toStringAsFixed(0)}% match',
                      style: const TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.university.name,
                    style: const TextStyle(
                      fontSize: 24,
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
                        widget.university.country,
                        style: const TextStyle(color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _sectionTitle('About University'),
                  Text(
                    widget.university.about,
                    style: const TextStyle(height: 1.5),
                  ),
                  const SizedBox(height: 24),
                  _sectionTitle('Admission Requirements'),
                  _detailRow('Type', widget.university.type),
                  _detailRow('Level', widget.university.level),
                  _detailRow('Field', widget.university.field),
                  _detailRow(
                      'Min GPA', widget.university.minGpa.toStringAsFixed(1)),
                  if (widget.university.budgetRange.isNotEmpty)
                    _detailRow('Budget', widget.university.budgetRange),
                  if (widget.university.popularity > 0)
                    _detailRow('Popularity', '${widget.university.popularity}%'),
                  _detailRow(
                    'Requirements',
                    widget.university.requirements.isEmpty
                        ? 'Contact university for requirements'
                        : widget.university.requirements,
                  ),
                  const SizedBox(height: 24),
                  _sectionTitle('Programs'),
                  ...widget.university.programs.map(
                    (program) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle,
                              size: 16, color: AppTheme.primary),
                          const SizedBox(width: 8),
                          Expanded(child: Text(program)),
                        ],
                      ),
                    ),
                  ),
                  if (widget.university.subfields.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _sectionTitle('Specializations'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: widget.university.subfields
                          .map(
                            (tag) => Chip(
                              label: Text(tag),
                              backgroundColor:
                                  AppTheme.primary.withValues(alpha: 0.1),
                              labelStyle:
                                  const TextStyle(color: AppTheme.primary),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 24),
                  _sectionTitle('Scholarships'),
                  if (widget.university.scholarships.isEmpty)
                    const Text(
                      'No scholarship data yet. Check the university website.',
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                  ...widget.university.scholarships.map((scholarship) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            scholarship.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _detailRow('Coverage', scholarship.coverage),
                          _detailRow('Deadline', scholarship.deadline),
                          _detailRow('Eligibility', scholarship.eligibility),
                          const SizedBox(height: 12),
                          const Text(
                            'Documents required',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: scholarship.documentsRequired
                                .map((doc) => Chip(
                                      label: Text(doc),
                                      backgroundColor:
                                          AppTheme.primary.withValues(alpha: 0.1),
                                      labelStyle:
                                          const TextStyle(color: AppTheme.primary),
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  _sectionTitle('Deadlines'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: widget.university.scholarships.isEmpty
                        ? [
                            Chip(
                              label: Text(
                                widget.university.deadline.isEmpty
                                    ? 'Contact university'
                                    : widget.university.deadline,
                              ),
                              backgroundColor:
                                  AppTheme.primary.withValues(alpha: 0.1),
                              labelStyle:
                                  const TextStyle(color: AppTheme.primary),
                            ),
                          ]
                        : widget.university.scholarships
                            .map(
                              (scholarship) => Chip(
                                label: Text(scholarship.deadline),
                                backgroundColor:
                                    AppTheme.primary.withValues(alpha: 0.1),
                                labelStyle:
                                    const TextStyle(color: AppTheme.primary),
                              ),
                            )
                            .toList(),
                  ),
                  const SizedBox(height: 24),
                  _sectionTitle('How to Apply'),
                  _timelineStep(1, 'Register on website'),
                  _timelineStep(2, 'Prepare documents'),
                  _timelineStep(3, 'Submit application'),
                  _timelineStep(4, 'Wait for result'),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Application flow coming soon.'),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text('Apply Now'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StreamBuilder<List<String>>(
                          stream: uid == null
                              ? const Stream.empty()
                              : FirestoreService.instance.favoritesStream(uid),
                          builder: (context, snapshot) {
                            final favorites = snapshot.data ?? [];
                            final isFav =
                                favorites.contains(widget.university.id);
                            return OutlinedButton.icon(
                              onPressed: uid == null
                                  ? null
                                  : () async {
                                      if (isFav) {
                                        await FirestoreService.instance
                                            .removeFavorite(
                                                uid, widget.university.id);
                                      } else {
                                        await FirestoreService.instance
                                            .addFavorite(
                                                uid, widget.university.id);
                                      }
                                    },
                              icon: Icon(
                                isFav
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color:
                                    isFav ? Colors.pinkAccent : AppTheme.primary,
                              ),
                              label: Text(
                                isFav ? 'Saved' : 'Save',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                side: const BorderSide(color: AppTheme.primary),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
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

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(color: AppTheme.textMuted),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _timelineStep(int step, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: AppTheme.primary,
              child: Text(
                step.toString(),
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
            Container(
              width: 2,
              height: 30,
              color: AppTheme.primary.withValues(alpha: 0.3),
            ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(text),
          ),
        ),
      ],
    );
  }
}
