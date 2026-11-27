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

/// Colours, icon and label for a request status.
class StatusStyle {
  const StatusStyle(this.label, this.background, this.foreground, this.icon);

  final String label;
  final Color background;
  final Color foreground;
  final IconData icon;

  static StatusStyle of(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'accepted':
        return const StatusStyle('Approved', AppColors.leafSoft,
            AppColors.leafInk, Icons.check_circle_rounded);
      case 'rejected':
        return const StatusStyle('Declined', AppColors.claySoft, AppColors.clay,
            Icons.cancel_rounded);
      default:
        return const StatusStyle('Pending', AppColors.apricotSoft,
            AppColors.apricotInk, Icons.schedule_rounded);
    }
  }
}

/// A soft pill showing whether a request is pending, approved or declined.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final String? status;

  @override
  Widget build(BuildContext context) {
    final style = StatusStyle.of(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 14, color: style.foreground),
          const SizedBox(width: 4),
          Text(
            style.label,
            style: TextStyle(
              color: style.foreground,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// A small icon and text pair used for details inside cards.
class DetailLine extends StatelessWidget {
  const DetailLine({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.muted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppColors.ink),
          ),
        ),
      ],
    );
  }
}

/// Rounded square holding a leave type's icon, tinted by status.
class LeaveTypeBadge extends StatelessWidget {
  const LeaveTypeBadge({super.key, required this.type, this.status});

  final String? type;
  final String? status;

  @override
  Widget build(BuildContext context) {
    final style = StatusStyle.of(status);
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: status == null ? AppColors.mint : style.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        leaveTypeIcon(type),
        color: status == null ? AppColors.evergreen : style.foreground,
      ),
    );
  }
}

/// A friendly placeholder for a tab with nothing to show yet.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.color = AppColors.evergreen,
    this.background = AppColors.mint,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(
        children: [
          Container(
            width: 96,
            height: 96,
            decoration:
                BoxDecoration(color: background, shape: BoxShape.circle),
            child: Icon(icon, size: 44, color: color),
          ),
          const SizedBox(height: 20),
          Text(title,
              textAlign: TextAlign.center,
              style: textTheme.titleLarge
                  ?.copyWith(color: AppColors.evergreenDark)),
          const SizedBox(height: 8),
          Text(message,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.muted)),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(minimumSize: const Size(180, 48)),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
