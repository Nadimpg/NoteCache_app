import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// A form field for an optional calendar date: tap to pick, ✕ to clear.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.firstDate,
    required this.lastDate,
    this.errorText,
    this.helperText,
    this.icon = Icons.event_outlined,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final DateTime firstDate;
  final DateTime lastDate;
  final String? errorText;
  final String? helperText;
  final IconData icon;

  Future<void> _pick(BuildContext context) async {
    // Otherwise the last text field regains focus when the picker closes
    // and the keyboard pops up again.
    FocusManager.instance.primaryFocus?.unfocus();
    final initial = value ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(firstDate)
          ? firstDate
          : initial.isAfter(lastDate)
          ? lastDate
          : initial,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: label,
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = value == null ? null : DateFormat.yMMMd().format(value!);

    return Semantics(
      button: true,
      label: '$label, ${text ?? 'not set'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => _pick(context),
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        child: InputDecorator(
          isEmpty: value == null,
          decoration: InputDecoration(
            labelText: label,
            helperText: helperText,
            errorText: errorText,
            errorMaxLines: 2,
            prefixIcon: Icon(icon),
            suffixIcon: value == null
                ? null
                : IconButton(
                    onPressed: () => onChanged(null),
                    tooltip: 'Clear $label',
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
          child: Text(text ?? '', style: theme.textTheme.bodyLarge),
        ),
      ),
    );
  }
}
