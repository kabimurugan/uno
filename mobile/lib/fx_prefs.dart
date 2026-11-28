import 'package:material_ui/material_ui.dart';

/// Local visual preferences (Phase 2 — not persisted yet).
abstract final class FxPrefs {
  static final ValueNotifier<bool> reduced = ValueNotifier(false);
  static final ValueNotifier<bool> sound = ValueNotifier(true);
}
