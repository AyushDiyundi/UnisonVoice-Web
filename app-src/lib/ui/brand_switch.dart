import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/motion.dart';
import '../theme/brand.dart';

/// Consent switch with a live state label: OFF = grey track, knob left,
/// "Nicht erlaubt"; ON = Petrol track, knob right, "Erlaubt". The label always
/// matches the stored value (tested both directions).
class BrandSwitch extends StatelessWidget {
  const BrandSwitch({
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.disabledLabel,
    super.key,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool enabled;

  /// Label for the unavailable state (e.g. "Noch nicht verfügbar"); shown
  /// instead of "Nicht erlaubt" when the switch is disabled.
  final String? disabledLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final label = !enabled && disabledLabel != null
        ? disabledLabel!
        : (value ? l10n.consentAllowed : l10n.consentNotAllowed);
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Switch(
          value: value,
          onChanged: enabled ? onChanged : null,
          activeTrackColor: Brand.petrol,
        ),
        const SizedBox(width: 8),
        // Flexible: longer labels (e.g. "Noch nicht verfügbar") wrap instead
        // of overflowing the card row.
        Flexible(
          child: AnimatedSwitcher(
            duration: Motion.quick,
            child: Text(
              label,
              key: ValueKey(label),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: enabled && value ? Brand.petrol : Brand.nachtblau,
                  ),
            ),
          ),
        ),
      ],
    );
    // A disabled switch must look disabled, not broken (Z-09 review) and be
    // announced as unavailable to screen readers.
    if (!enabled) {
      return Semantics(
        enabled: false,
        label: label,
        child: Opacity(opacity: 0.6, child: row),
      );
    }
    return row;
  }
}
