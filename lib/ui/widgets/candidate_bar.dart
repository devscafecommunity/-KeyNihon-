import 'package:flutter/material.dart';

/// Barra de candidatos: até 3-8 cartões tocáveis, consoante a fase da lição.
class CandidateBar extends StatelessWidget {
  final List<String> candidates;
  final String? highlighted;
  final ValueChanged<String> onSelect;

  const CandidateBar({
    super.key,
    required this.candidates,
    required this.onSelect,
    this.highlighted,
  });

  @override
  Widget build(BuildContext context) {
    if (candidates.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: candidates.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final candidate = candidates[i];
          final isHighlighted = highlighted == candidate;
          return Material(
            color: isHighlighted ? scheme.primaryContainer : scheme.surface,
            borderRadius: BorderRadius.circular(12),
            elevation: isHighlighted ? 3 : 1,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onSelect(candidate),
              child: Container(
                width: 64,
                alignment: Alignment.center,
                child: Text(candidate, style: const TextStyle(fontSize: 22)),
              ),
            ),
          );
        },
      ),
    );
  }
}
