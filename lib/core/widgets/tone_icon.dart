import 'package:flutter/material.dart';
import 'package:jivodsr/core/theme/app_colors.dart';

/// A foreground/background colour pair taken from the app palette.
typedef Tone = ({Color fg, Color bg});

/// Colour pairs used to give list rows some variety. All come from
/// [AppColors], so they stay on-theme.
const List<Tone> kTones = [
  (fg: AppColors.activeFg, bg: AppColors.activeBg), // green
  (fg: AppColors.holidayFg, bg: AppColors.holidayBg), // indigo
  (fg: AppColors.halfDayFg, bg: AppColors.halfDayBg), // amber
  (fg: AppColors.violet, bg: Color(0xFFF3EEFF)), // violet
  (fg: AppColors.warnFg, bg: AppColors.warnBg), // orange
];

/// Picks a stable tone for an id, so the same row always gets the same colour.
Tone toneFor(int seed) => kTones[seed.abs() % kTones.length];

/// Rounded, softly tinted square with an icon (or initials) in the middle.
class ToneIcon extends StatelessWidget {
  const ToneIcon({
    super.key,
    required this.tone,
    this.icon,
    this.text,
    this.size = 44,
  }) : assert(icon != null || text != null);

  final Tone tone;
  final IconData? icon;
  final String? text;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tone.bg, Color.lerp(tone.bg, tone.fg, 0.18)!],
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: icon != null
          ? Icon(icon, color: tone.fg, size: size * 0.5)
          : Text(
              text!,
              style: TextStyle(
                color: tone.fg,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.36,
              ),
            ),
    );
  }
}

/// Up to two initials from a name, e.g. "Nathuram Rakesh Kumar" → "NR".
String initialsOf(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  return parts.take(2).map((part) => part[0].toUpperCase()).join();
}
