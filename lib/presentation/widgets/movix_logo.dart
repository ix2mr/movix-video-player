import 'package:flutter/material.dart';

import '../../core/theme/movix_theme.dart';

class MovixLogo extends StatelessWidget {
  final double size;
  final bool showWordmark;

  const MovixLogo({
    super.key,
    this.size = 36,
    this.showWordmark = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.28),
            boxShadow: [
              BoxShadow(
                color: MovixColors.accentCrimson.withValues(alpha: 0.35),
                blurRadius: size * 0.45,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            'assets/images/movix_icon.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              decoration: const BoxDecoration(
                gradient: MovixColors.brandGradient,
              ),
              child: Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: size * 0.65,
              ),
            ),
          ),
        ),
        if (showWordmark) ...[
          const SizedBox(width: 10),
          ShaderMask(
            shaderCallback: (bounds) =>
                MovixColors.brandGradient.createShader(bounds),
            child: Text(
              'MOVIX',
              style: TextStyle(
                fontSize: size * 0.58,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.2,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
