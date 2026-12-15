import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import 'custom_text_field.dart';

/// A [CustomTextField] that suggests existing values as the user types,
/// while still accepting new text.
class AutocompleteTextField extends StatelessWidget {
  const AutocompleteTextField({
    super.key,
    required this.label,
    required this.controller,
    required this.focusNode,
    required this.suggestionsFor,
    this.hint,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.maxLength,
    this.onChanged,
    this.textInputAction = TextInputAction.next,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode focusNode;

  /// Suggestions for the current text (already filtered and ordered).
  final List<String> Function(String text) suggestionsFor;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final IconData? prefixIcon;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final TextInputAction textInputAction;

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<String>(
      textEditingController: controller,
      focusNode: focusNode,
      optionsBuilder: (value) => suggestionsFor(value.text),
      onSelected: (value) => onChanged?.call(value),
      fieldViewBuilder: (context, textController, node, onSubmitted) =>
          CustomTextField(
            label: label,
            hint: hint,
            helperText: helperText,
            errorText: errorText,
            prefixIcon: prefixIcon,
            controller: textController,
            focusNode: node,
            maxLength: maxLength,
            textCapitalization: TextCapitalization.words,
            textInputAction: textInputAction,
            onChanged: onChanged,
            onSubmitted: (_) => onSubmitted(),
          ),
      optionsViewBuilder: (context, onSelected, options) {
        final scheme = Theme.of(context).colorScheme;
        return Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Material(
              elevation: 3,
              color: scheme.surfaceContainerHigh,
              borderRadius: AppRadius.mdAll,
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxHeight: 240,
                  maxWidth: 480,
                ),
                child: ListView(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  children: [
                    for (final option in options)
                      ListTile(
                        title: Text(option),
                        onTap: () => onSelected(option),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
