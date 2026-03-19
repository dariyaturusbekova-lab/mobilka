import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ChipSelector extends StatelessWidget {
  final List<String> options;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  const ChipSelector({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((option) {
        final isSelected = selected.contains(option);
        return ChoiceChip(
          label: Text(option),
          selected: isSelected,
          selectedColor: AppTheme.primary.withValues(alpha: 0.2),
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: isSelected
                  ? AppTheme.primary
                  : AppTheme.primary.withValues(alpha: 0.2),
            ),
          ),
          onSelected: (_) {
            final updated = [...selected];
            if (isSelected) {
              updated.remove(option);
            } else {
              updated.add(option);
            }
            onChanged(updated);
          },
        );
      }).toList(),
    );
  }
}
