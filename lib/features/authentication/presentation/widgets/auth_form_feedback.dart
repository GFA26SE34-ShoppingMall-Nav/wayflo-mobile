import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/errors/failure.dart';

/// A server field error belongs beside its input; account/network errors stay
/// at form level. Routing uses structured error codes, never message matching.
class AuthFormErrors {
  const AuthFormErrors(this.fields, this.message);
  final Map<String, String> fields;
  final String? message;

  factory AuthFormErrors.from(Failure failure, Set<String> available) {
    final fields = <String, String>{};
    if ({
      'VALIDATION_FAILED',
      'BUSINESS_RULE_VIOLATION',
    }.contains(failure.code)) {
      for (final entry in (failure.details ?? {}).entries) {
        final key = entry.key.toString();
        final value = entry.value;
        final message = value is String
            ? value
            : value is List
            ? value.whereType<String>().join(' ')
            : '';
        if (available.contains(key) && message.trim().isNotEmpty) {
          fields[key] = message.trim();
        }
      }
    }
    final field = switch (failure.code) {
      'EMAIL_ALREADY_REGISTERED' => 'email',
      'PHONE_ALREADY_REGISTERED' =>
        available.contains('phone') ? 'phone' : 'phoneNumber',
      'INVALID_CREDENTIALS' =>
        available.contains('oldPassword') ? 'oldPassword' : 'password',
      'PASSWORD_POLICY_VIOLATION' =>
        available.contains('newPassword') ? 'newPassword' : 'password',
      'TOKEN_INVALID' || 'TOKEN_EXPIRED' || 'TOKEN_REUSED' => 'token',
      _ => null,
    };
    if (field != null && available.contains(field)) {
      fields.putIfAbsent(field, () => failure.message);
    }
    return AuthFormErrors(fields, fields.isEmpty ? failure.message : null);
  }
}

/// Plain web-style form alert. It is intentionally separate from floating toasts.
class AuthFormNotice extends StatelessWidget {
  const AuthFormNotice(
    this.message, {
    super.key,
    this.actionLabel,
    this.onAction,
  });
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: WayFloTokens.dangerFill,
        borderRadius: WayFloTokens.radiusControl,
        border: Border.all(color: WayFloTokens.dangerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            style: WayFloTypography.subheadline.copyWith(
              color: WayFloTokens.dangerText,
              fontWeight: WayFloTypography.medium,
              height: 1.45,
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 44),
                foregroundColor: WayFloTokens.dangerText,
                textStyle: WayFloTypography.subheadline.copyWith(
                  fontWeight: WayFloTypography.semibold,
                  decoration: TextDecoration.underline,
                ),
              ),
              child: Text(actionLabel!),
            ),
        ],
      ),
    ),
  );
}
