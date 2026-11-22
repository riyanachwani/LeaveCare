import 'package:flutter/material.dart';
import 'package:leavecare/widget/app_colors.dart';

/// The leave types and time-off choices offered in the request form.
const leaveTypes = ['Vacation', 'Sick Leave', 'Personal Reasons', 'Other'];
const timeOffOptions = [
  'Multiple Days',
  'Full Day',
  'Half Day',
  'Specific Hours'
];

/// An icon for each leave type, used in the form, history and approvals.
IconData leaveTypeIcon(String? type) {
  switch ((type ?? '').toLowerCase()) {
    case 'vacation':
      return Icons.beach_access_rounded;
    case 'sick leave':
      return Icons.medical_services_outlined;
    case 'personal reasons':
      return Icons.self_improvement_rounded;
    default:
      return Icons.event_note_rounded;
  }
}

/// A white rounded card with a small heading, used to group form fields
/// and details.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, this.title, required this.child});

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Text(
                title!,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: AppColors.evergreenDark),
              ),
              const SizedBox(height: 14),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// A row of choice chips that takes part in form validation.
class ChoiceChipsField extends StatelessWidget {
  const ChoiceChipsField({
    super.key,
    required this.options,
    required this.onChanged,
    this.validator,
    this.iconFor,
  });

  final List<String> options;
  final ValueChanged<String> onChanged;
  final FormFieldValidator<String>? validator;
  final IconData Function(String option)? iconFor;

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      validator: validator,
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in options)
                ChoiceChip(
                  showCheckmark: false,
                  avatar: iconFor == null
                      ? null
                      : Icon(
                          iconFor!(option),
                          size: 18,
                          color: field.value == option
                              ? AppColors.evergreen
                              : AppColors.muted,
                        ),
                  label: Text(option),
                  selected: field.value == option,
                  side: BorderSide(
                    color: field.value == option
                        ? AppColors.evergreen
                        : AppColors.line,
                  ),
                  onSelected: (_) {
                    field.didChange(option);
                    onChanged(option);
                  },
                ),
            ],
          ),
          if (field.hasError)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4),
              child: Text(
                field.errorText!,
                style: const TextStyle(color: AppColors.clay, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}
