import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_design.dart';

/// Decorative reference artwork, never an environmental observation or map.
/// Static artwork respects reduced motion without a repeating ticker.
class WelcomeAtlas extends StatelessWidget {
  const WelcomeAtlas({super.key});
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: ExcludeSemantics(
          child: SvgPicture.string(
            _atlas,
            fit: BoxFit.contain,
            matchTextDirection: false,
          ),
        ),
      ),
      Positioned(
        right: 4,
        bottom: 8,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .88),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1717342D),
                offset: Offset(0, 10),
                blurRadius: 30,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.grass, color: AppColors.green, size: 18),
              const SizedBox(width: 9),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppCopy.text('Regional outlook', 'علاقائی جائزہ'),
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  Text(
                    AppCopy.text('Clear, useful, local', 'واضح، مفید، مقامی'),
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

const _atlas = '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 360 280">
<path fill="#E5EDDB" d="M33 177c18-83 66-132 139-144 68-11 137 27 155 101 17 71-31 113-90 130-68 19-222-4-204-87Z"/>
<g fill="none" stroke="#A8B99D" stroke-width="1.2">
<path d="M54 179c22-67 62-104 122-116 54-11 110 16 130 72 20 57-23 91-75 107-57 17-193-1-177-63Z"/>
<path d="M80 178c19-48 53-76 99-85 42-8 84 12 101 52 17 42-19 68-60 80-45 13-153 0-140-47Z"/>
<path d="M107 176c16-31 40-49 72-55 29-5 60 8 72 35 12 28-14 46-44 54-32 9-109 0-100-34Z"/>
</g><path fill="none" stroke="#5D8C97" stroke-width="2" stroke-linecap="round" stroke-dasharray="3 5" d="M42 225c48-20 74-17 105-1 42 22 70 17 100-2 23-15 49-18 78-6"/>
<circle cx="210" cy="126" r="24" fill="#36734C" opacity=".12"/>
<path fill="#36734C" d="M210 113c-7 0-12 5-12 12 0 10 12 22 12 22s12-12 12-22c0-7-5-12-12-12Zm0 16a5 5 0 1 1 0-10 5 5 0 0 1 0 10Z"/>
<path fill="none" stroke="#B19B5F" stroke-width="2" stroke-linecap="round" d="M84 205c8-17 16-33 25-47M109 205c8-17 16-33 25-47M134 205c8-17 16-33 25-47"/>
</svg>''';
