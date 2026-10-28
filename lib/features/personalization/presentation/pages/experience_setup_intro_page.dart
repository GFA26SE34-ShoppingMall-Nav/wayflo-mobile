import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/user_type_page.dart';

class ExperienceSetupIntroPage extends StatefulWidget {
  const ExperienceSetupIntroPage({
    super.key,
    required this.fullName,
    required this.email,
  });

  final String fullName;
  final String email;

  @override
  State<ExperienceSetupIntroPage> createState() =>
      _ExperienceSetupIntroPageState();
}

class _ExperienceSetupIntroPageState extends State<ExperienceSetupIntroPage> {
  bool _skipping = false;

  String get _displayName {
    final value = widget.fullName.trim();
    return value.isEmpty ? 'bạn' : value.split(RegExp(r'\s+')).last;
  }

  void _start(BuildContext context) {
    final draft = VisitorProfileDraft(
      fullName: widget.fullName,
      email: widget.email,
    );
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => UserTypePage(draft: draft)));
  }

  Future<void> _skip() async {
    if (_skipping) return;
    setState(() => _skipping = true);
    try {
      // Skipping is local onboarding state, not consent to personalized data.
      await AppDependencies.onboardingStorage.setOnboardingCompleted(
        widget.email,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const HomePage()),
        (_) => false,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _skipping = false);
      AppTopNotification.showError(
        context,
        'Chưa thể bỏ qua thiết lập. Vui lòng thử lại.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DashEntryPage(
      plainBackground: true,
      footer: Row(
        children: [
          Expanded(
            flex: 2,
            child: DashEntryButton(
              'Để sau',
              outlined: true,
              loading: _skipping,
              onPressed: _skipping ? null : _skip,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: DashEntryButton(
              'Bắt đầu',
              icon: const Icon(Icons.arrow_forward_rounded, size: 20),
              onPressed: _skipping ? null : () => _start(context),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DashEntryBrand(),
          const SizedBox(height: 32),
          Text('Chào $_displayName!', style: EntryText.pageTitle),
          const SizedBox(height: 12),
          Text(
            'Khám phá theo\ncách bạn thích',
            style: EntryText.pageTitle.copyWith(
              fontSize: 32,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 24),
          const _IntroArtwork(),
        ],
      ),
    );
  }
}

class _IntroArtwork extends StatelessWidget {
  const _IntroArtwork();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: 1,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const RadialGradient(
          radius: .72,
          colors: [Colors.white, Colors.white, Colors.transparent],
          stops: [0, .72, 1],
        ).createShader(bounds),
        child: Image.asset(
          'assets/backgrounds/entry/personalization-discovery-map.png',
          fit: BoxFit.contain,
          cacheWidth: 1080,
          filterQuality: FilterQuality.medium,
        ),
      ),
    ),
  );
}
