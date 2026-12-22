import 'package:flutter/material.dart';
import 'plans.dart';
import 'paper_layout.dart';

final nightMode = ValueNotifier<bool>(false);
ThemeData plannerTheme(bool dark, {Color seed = const Color(0xff1764a1), Color? active, Color? tint}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: active ?? (dark ? const Color(0xff98d8ff) : seed),
    onPrimary: dark ? const Color(0xff102f2e) : Colors.white,
    surface: Color(dark ? 0xff1c2c36 : 0xffffffff),
    onSurface: Color(dark ? 0xfff1f9f8 : 0xff192e3c),
    primaryContainer: tint ?? Color(dark ? 0xff163b56 : 0xffe9f3f9),
    onPrimaryContainer: active ?? seed,
    outlineVariant: Color(dark ? 0xff354952 : 0xffdfe7e8),
    onSurfaceVariant: Color(dark ? 0xffb2c3ca : 0xff576b74),
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(13));
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: scheme.outlineVariant),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'ReadexPro',
    fontFamilyFallback: paperFontFallback,
    colorScheme: scheme,
    bottomSheetTheme: BottomSheetThemeData(
      showDragHandle: false,
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    chipTheme: ChipThemeData(
      selectedColor: scheme.primaryContainer,
      backgroundColor: scheme.surface,
      side: BorderSide(color: scheme.outlineVariant),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    scaffoldBackgroundColor: Color(dark ? 0xff101d25 : 0xfff4f7f7),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: border,
      enabledBorder: border,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'ReadexPro',
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: scheme.onSurface,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(44, 47), shape: shape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 46),
        shape: shape,
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    dividerColor: scheme.outlineVariant,
  );
}

class PlanBanner extends StatelessWidget {
  const PlanBanner({super.key, required this.grade, required this.annual});
  final int grade;
  final bool annual;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final w = bounds.maxWidth;
      return ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Container(
          height: (w * .285).clamp(88.0, 136.0),
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xff149684), Color(0xff087a72), Color(0xff075657)]),
          ),
          child: Stack(
            children: [
              const Positioned.fill(child: CustomPaint(painter: _Grid())),
              Positioned(
                top: 0,
                bottom: 1,
                left: 2,
                width: w * .43,
                child: Image.asset('assets/planner.webp', fit: BoxFit.contain),
              ),
              Positioned(
                right: w * .05,
                top: 0,
                bottom: 0,
                width: w * .52,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 230),
                  child: Column(
                    key: ValueKey((annual, grade)),
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          annual ? 'الخطة السنوية' : 'الخطة اليومية',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: w > 440 ? 31 : 25,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'الرياضيات   •   ${gradeName(grade)}',
                          style: TextStyle(color: Colors.white, fontSize: w > 440 ? 14 : 11.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Grid extends CustomPainter {
  const _Grid();
  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0x20ffffff)
      ..strokeWidth = .7;
    for (double x = 0; x < w * .6; x += 22) {
      c.drawLine(Offset(x, 0), Offset(x, h), p);
    }
    for (double y = 0; y < h; y += 22) {
      c.drawLine(Offset(0, y), Offset(w * .6, y), p);
    }
    for (final r in [.4, .48, .56]) {
      c.drawCircle(
        Offset(w * .13, h * 1.1),
        w * r,
        p
          ..strokeWidth = w * .07
          ..color = const Color(0x07dbffed),
      );
    }
  }

  @override
  bool shouldRepaint(_Grid oldDelegate) => false;
}

class PlanTab extends StatelessWidget {
  const PlanTab({
    super.key,
    required this.identifier,
    required this.label,
    required this.icon,
    required this.selected,
    required this.tap,
  });
  final String identifier;
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback tap;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final annual = identifier == 'plan_annual';
    final tint = annual ? Color(dark ? 0xff1e3d55 : 0xffe7f2fc) : Color(dark ? 0xff173f40 : 0xffe3f6f1);
    final ink = annual ? Color(dark ? 0xffa3d7ff : 0xff145983) : Color(dark ? 0xff8de9d3 : 0xff056b60);
    final foreground = selected ? Colors.white : ink;
    final active = annual
        ? const [Color(0xff226fa4), Color(0xff144f7b)]
        : const [Color(0xff098174), Color(0xff05665f)];
    final radius = BorderRadius.circular(13);
    return Expanded(
      child: Semantics(
        identifier: identifier,
        selected: selected,
        button: true,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          height: 48,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: selected ? active : [tint, tint],
            ),
            borderRadius: radius,
            boxShadow: selected
                ? const [BoxShadow(color: Color(0x26102f40), blurRadius: 6, offset: Offset(0, 2))]
                : const [],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: radius,
              onTap: tap,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, color: foreground, size: 20),
                          const SizedBox(width: 7),
                          Text(
                            label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 14,
                              color: foreground,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (selected)
                    Positioned(
                      bottom: 4,
                      child: Container(
                        key: const Key('selected-plan-marker'),
                        width: 28,
                        height: 3,
                        decoration: BoxDecoration(
                          color: const Color(0xffffd078),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
