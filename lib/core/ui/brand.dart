import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/tokens.dart';

/// Brand wordmark (owner 2026-12-02, replaces the "হ" monogram): the company name ([AppLocalizations.appName],
/// "হাওলাদার ইলেকট্রনিক্স" / "Howlader Electronics") in white on a brand.600 rounded plate, or brand.600 on white
/// when [inverted]. [size] is the plate's height. The name never wraps and is scaled down to fit the width it is
/// given (320 dp, font scale 1.3). TalkBack reads the name.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 56, this.inverted = false});
  final double size;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final bg = inverted ? Neutral.c0 : Brand.c600;
    final fg = inverted ? Brand.c600 : Neutral.c0;
    final name = AppLocalizations.of(context).appName;
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: Container(
        key: const Key('brand-wordmark'),
        height: size,
        padding: EdgeInsets.symmetric(horizontal: size * 0.32),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(size * 0.28),
          boxShadow: inverted ? null : [BoxShadow(color: Brand.c600.withValues(alpha: 0.28), blurRadius: size * 0.35, offset: Offset(0, size * 0.12))],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: Text(
            name,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: size * 0.36, height: 1.2, letterSpacing: 0.2, color: fg),
          ),
        ),
      ),
    );
  }
}

/// Gradient hero used on auth / onboarding screens.
class BrandHero extends StatelessWidget {
  const BrandHero({super.key, required this.title, this.subtitle, this.height = 260, this.child});
  final String title;
  final String? subtitle;
  final double height;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      height: height,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Brand.c700, Brand.c600, Brand.c500]),
      ),
      child: Stack(
        children: [
          Positioned(right: -60, top: -40, child: _Circle(220, Neutral.c0.withValues(alpha: 0.07))),
          Positioned(right: 40, bottom: -70, child: _Circle(160, Neutral.c0.withValues(alpha: 0.06))),
          Positioned(left: -30, bottom: 30, child: _Circle(90, Neutral.c0.withValues(alpha: 0.05))),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.s24, Space.s24, Space.s24, Space.s32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const BrandMark(size: 52, inverted: true),
                  const SizedBox(height: Space.s20),
                  Text(title, style: t.headlineMedium!.copyWith(color: Neutral.c0)),
                  if (subtitle != null) ...[
                    const SizedBox(height: Space.s4),
                    Text(subtitle!, style: t.bodyLarge!.copyWith(color: Brand.c100)),
                  ],
                  ?child,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle(this.size, this.color);
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(width: size, height: size, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}
