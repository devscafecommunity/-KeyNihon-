import 'package:flutter/material.dart';

import '../../engine/romaji_kana_engine.dart';

/// Custom KeyNihon keyboard: one widget, three skins (Romaji QWERTY,
/// Hiragana grid, Katakana grid), sharing the same callback contract so the
/// lesson screen never needs to know which mode is active.
class KeynihonKeyboard extends StatelessWidget {
  final InputMode mode;
  final ValueChanged<String> onKey;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onSubmit;
  final String? nextGuidedKey;

  const KeynihonKeyboard({
    super.key,
    required this.mode,
    required this.onKey,
    required this.onBackspace,
    required this.onClear,
    required this.onSubmit,
    this.nextGuidedKey,
  });

  @override
  Widget build(BuildContext context) {
    switch (mode) {
      case InputMode.romaji:
        return _RomajiKeyboard(
          onKey: onKey,
          onBackspace: onBackspace,
          onClear: onClear,
          onSubmit: onSubmit,
          nextGuidedKey: nextGuidedKey,
        );
      case InputMode.hiragana:
        return _KanaGrid(
          katakana: false,
          onKey: onKey,
          onBackspace: onBackspace,
          onClear: onClear,
          onSubmit: onSubmit,
        );
      case InputMode.katakana:
        return _KanaGrid(
          katakana: true,
          onKey: onKey,
          onBackspace: onBackspace,
          onClear: onClear,
          onSubmit: onSubmit,
        );
    }
  }
}

class _KeyButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool glowing;
  final String? sublabel;

  const _KeyButton({
    required this.label,
    required this.onTap,
    this.glowing = false,
    this.sublabel,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(2.0),
      child: Material(
        color: glowing ? scheme.primary : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        elevation: glowing ? 4 : 0,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            width: 34,
            height: 44,
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: glowing ? FontWeight.bold : FontWeight.normal,
                    color: glowing ? scheme.onPrimary : scheme.onSurface,
                  ),
                ),
                if (sublabel != null)
                  Text(
                    sublabel!,
                    style: TextStyle(
                      fontSize: 9,
                      color: (glowing ? scheme.onPrimary : scheme.onSurface)
                          .withValues(alpha: 0.6),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UtilRow extends StatelessWidget {
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onSubmit;

  const _UtilRow({
    required this.onBackspace,
    required this.onClear,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        TextButton.icon(
          onPressed: onClear,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Limpar'),
        ),
        TextButton.icon(
          onPressed: onBackspace,
          icon: const Icon(Icons.backspace_outlined, size: 18),
          label: const Text('Apagar'),
        ),
        FilledButton.icon(
          onPressed: onSubmit,
          icon: const Icon(Icons.check, size: 18),
          label: const Text('Confirmar'),
        ),
      ],
    );
  }
}

const _romajiRows = [
  ['q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p'],
  ['a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l'],
  ['z', 'x', 'c', 'v', 'b', 'n', 'm', '-'],
];

class _RomajiKeyboard extends StatelessWidget {
  final ValueChanged<String> onKey;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onSubmit;
  final String? nextGuidedKey;

  const _RomajiKeyboard({
    required this.onKey,
    required this.onBackspace,
    required this.onClear,
    required this.onSubmit,
    this.nextGuidedKey,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in _romajiRows)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final key in row)
                _KeyButton(
                  label: key,
                  glowing: nextGuidedKey != null && nextGuidedKey == key,
                  onTap: () => onKey(key),
                ),
            ],
          ),
        const SizedBox(height: 6),
        _UtilRow(onBackspace: onBackspace, onClear: onClear, onSubmit: onSubmit),
      ],
    );
  }
}

// 5-column gojūon grid (columns: a/i/u/e/o), consonant rows in order.
const _gojuonRows = [
  ['a', 'i', 'u', 'e', 'o'],
  ['ka', 'ki', 'ku', 'ke', 'ko'],
  ['sa', 'shi', 'su', 'se', 'so'],
  ['ta', 'chi', 'tsu', 'te', 'to'],
  ['na', 'ni', 'nu', 'ne', 'no'],
  ['ha', 'hi', 'fu', 'he', 'ho'],
  ['ma', 'mi', 'mu', 'me', 'mo'],
  ['ya', '', 'yu', '', 'yo'],
  ['ra', 'ri', 'ru', 're', 'ro'],
  ['wa', '', '', '', 'wo'],
  ["n'", '', '', '', ''],
];

class _KanaGrid extends StatelessWidget {
  final bool katakana;
  final ValueChanged<String> onKey;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onSubmit;

  const _KanaGrid({
    required this.katakana,
    required this.onKey,
    required this.onBackspace,
    required this.onClear,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final table = katakana ? kKatakanaTable : kHiraganaTable;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 280,
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (final row in _gojuonRows)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final romaji in row)
                        if (romaji.isEmpty)
                          const SizedBox(width: 38)
                        else
                          _KeyButton(
                            label: table[romaji] ?? romaji,
                            sublabel: romaji.replaceAll("'", ''),
                            onTap: () => onKey(romaji),
                          ),
                    ],
                  ),
                if (katakana)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _KeyButton(label: 'ー', sublabel: '-', onTap: () => onKey('-')),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        _UtilRow(onBackspace: onBackspace, onClear: onClear, onSubmit: onSubmit),
      ],
    );
  }
}
