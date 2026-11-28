import '../widgets/game_card.dart';

CardData? cardFromServer(Map<String, dynamic>? raw) {
  if (raw == null) return null;
  final kind = raw['kind'] as String?;
  final color = raw['color'] as String?;
  final value = raw['value'] as int?;

  SuitColor? suit;
  if (color != null) {
    suit = switch (color) {
      'red' => SuitColor.red,
      'blue' => SuitColor.blue,
      'green' => SuitColor.green,
      'yellow' => SuitColor.yellow,
      _ => null,
    };
  }

  return switch (kind) {
    'number' when suit != null && value != null => CardData.number(suit, value),
    'skip' when suit != null => CardData.action(suit, CardAction.skip),
    'reverse' when suit != null => CardData.action(suit, CardAction.reverse),
    'draw2' when suit != null => CardData.action(suit, CardAction.drawTwo),
    'wild' => const CardData.wild(),
    'wild4' => const CardData.wildDrawFour(),
    _ => null,
  };
}

String? colorToServer(SuitColor? c) => switch (c) {
  SuitColor.red => 'red',
  SuitColor.blue => 'blue',
  SuitColor.green => 'green',
  SuitColor.yellow => 'yellow',
  null => null,
};
