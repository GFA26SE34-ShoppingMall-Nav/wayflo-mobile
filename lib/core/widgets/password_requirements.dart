import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import '../utils/input_validation.dart';
import 'liquid_glass_surface.dart';

/// One checklist for registration, password reset and password changes.
class PasswordRequirements extends StatelessWidget {
  const PasswordRequirements({super.key, required this.password});
  final String password;
  @override
  Widget build(BuildContext context) {
    final rules = PasswordValidation(password);
    return LiquidGlassSurface(
      borderRadius: WayFloTokens.radiusCard,
      shadow: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Mật khẩu an toàn', style: WayFloTypography.subheadline),
            const SizedBox(height: 12),
            for (final (label, complete) in [
              ('Từ 8 đến 255 ký tự', rules.length),
              ('Có chữ hoa và chữ thường', rules.mixedCase),
              ('Có số hoặc ký tự đặc biệt', rules.numberOrSpecial),
              ('Không có khoảng trắng ở giữa', rules.noWhitespace),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      complete
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 18,
                      color: complete
                          ? WayFloTokens.successText
                          : WayFloTokens.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        style: WayFloTypography.caption.copyWith(
                          color: complete
                              ? WayFloTokens.successText
                              : WayFloTokens.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
