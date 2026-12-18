import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import '../widgets/game_card.dart';

Future<void> showHowToPlaySheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF151B27),
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTheme.radiusLg),
      ),
    ),
    builder: (context) => const _HowToPlayBody(),
  );
}

class _HowToPlayBody extends StatefulWidget {
  const _HowToPlayBody();

  @override
  State<_HowToPlayBody> createState() => _HowToPlayBodyState();
}

class _HowToPlayBodyState extends State<_HowToPlayBody> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.9),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.spaceLg,
            AppTheme.spaceMd,
            AppTheme.spaceLg,
            AppTheme.spaceMd,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.menu_book_rounded,
                    color: AppTheme.gold,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'How to Play',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                    color: AppTheme.textDim,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _TabChip(
                    label: 'Basics',
                    selected: _tab == 0,
                    onTap: () => setState(() => _tab = 0),
                  ),
                  _TabChip(
                    label: 'Action & Wild Cards',
                    selected: _tab == 1,
                    onTap: () => setState(() => _tab = 1),
                  ),
                  _TabChip(
                    label: 'UNO & Challenges',
                    selected: _tab == 2,
                    onTap: () => setState(() => _tab = 2),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: switch (_tab) {
                    0 => const _BasicsTab(),
                    1 => const _ActionsTab(),
                    _ => const _UnoTab(),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppTheme.gold.withValues(alpha: 0.25),
      backgroundColor: AppTheme.navyDeep,
      side: BorderSide(
        color: selected ? AppTheme.gold : AppTheme.bevelTop,
      ),
      labelStyle: TextStyle(
        color: selected ? AppTheme.electricSoft : AppTheme.textDim,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
    );
  }
}

class _BasicsTab extends StatelessWidget {
  const _BasicsTab();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _RuleRow(
          card: CardData.number(SuitColor.red, 7),
          title: 'Match Colour, Number, or Symbol',
          desc:
              'Play a card matching the active colour, number, or action type of the top discard card — or play any Wild card.',
        ),
        SizedBox(height: 12),
        _RuleRow(
          card: CardData.number(SuitColor.blue, 4),
          title: 'Draw 1 & Play or Pass',
          desc:
              'If you have no play (or choose not to), tap the Draw pile to draw 1 card. If that drawn card is playable, you may play it right away or tap Pass.',
        ),
        SizedBox(height: 12),
        _RuleRow(
          card: CardData.number(SuitColor.green, 0),
          title: 'First to 0 Cards Wins',
          desc:
              'All rules are enforced by the live multiplayer server. Playable cards lift cleanly on your turn.',
        ),
      ],
    );
  }
}

class _ActionsTab extends StatelessWidget {
  const _ActionsTab();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _RuleRow(
          card: CardData.action(SuitColor.yellow, CardAction.skip),
          title: 'Skip',
          desc: 'The next player in turn order loses their turn.',
        ),
        SizedBox(height: 12),
        _RuleRow(
          card: CardData.action(SuitColor.blue, CardAction.reverse),
          title: 'Reverse',
          desc:
              'Flips turn direction! With 2 players, Reverse acts like a Skip so you go again immediately.',
        ),
        SizedBox(height: 12),
        _RuleRow(
          card: CardData.action(SuitColor.red, CardAction.drawTwo),
          title: 'Draw Two (+2)',
          desc:
              'Next player draws 2 cards and is skipped. Stacking +2/+4 is disabled in classic rules.',
        ),
        SizedBox(height: 12),
        _RuleRow(
          card: CardData.wild(),
          title: 'Wild',
          desc:
              'Play on anything and choose the next active colour (Red, Blue, Green, or Yellow).',
        ),
      ],
    );
  }
}

class _UnoTab extends StatelessWidget {
  const _UnoTab();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _RuleRow(
          card: CardData.wildDrawFour(),
          title: 'Wild Draw Four (+4) & Challenge',
          desc:
              'Legal only when you hold no card of the active colour. The next player may Accept (+4 & skip) or Challenge: if you bluffed, YOU draw 4; if legal, the challenger draws 6!',
        ),
        SizedBox(height: 12),
        _RuleRow(
          card: CardData.number(SuitColor.green, 9),
          title: 'Call UNO! on 1 Card',
          desc:
              'Select your second-to-last card and tap UNO to play & declare together, or tap UNO right after reaching 1 card.',
        ),
        SizedBox(height: 12),
        _RuleRow(
          card: CardData.number(SuitColor.red, 1),
          title: 'Catch Opponents!',
          desc:
              'If an opponent reaches 1 card without calling UNO, tap Catch before the next action to deal them +2 penalty cards!',
        ),
      ],
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({
    required this.card,
    required this.title,
    required this.desc,
  });

  final CardData card;
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          GameCard(width: 44, data: card),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppTheme.electricSoft,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.text,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
