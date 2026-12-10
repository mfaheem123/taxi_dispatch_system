// labeled_toggle.dart
//
// Inline toggle switch field (QUOTATION), matching the dashboard form's
// _quotationToggle() behaviour and booking_view/widgets alignment.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'booking_form_layout.dart';

class LabeledToggle extends StatelessWidget implements LabelledField {
  @override
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const LabeledToggle(
    this.label, {
    super.key,
    this.value = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Same vertical alignment nudge as LabeledCheckbox in stacked mode.
      padding: EdgeInsets.only(
        top: FormLayout.inlineOf(context)
            ? 0
            : Density.labelFont + Density.labelGap,
      ),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter): () {
            onChanged?.call(!value);
          },
        },
        child: InkWell(
          canRequestFocus: false,
          onTap: () => onChanged?.call(!value),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Switch(
                value: value,
                onChanged: onChanged,
                activeColor: fieldFocusColor,
                focusColor: fieldFocusColor.withValues(alpha: 0.15),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: kFormChromeFont,
                    fontSize: Density.fieldFont,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
