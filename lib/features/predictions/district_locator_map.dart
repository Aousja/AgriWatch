import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_design.dart';
import '../explore/models/explore_geography.dart';
import '../explore/services/explore_geography_service.dart';

String _key(String value) =>
    value.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');

const _ajk = 'Azad Kashmir';

/// Drought-API district -> map district (2019 boundaries). New districts are
/// shown inside the older district they were carved from; spellings differ.
const mapDistrictAliases = <String, String>{
  'Bagh': _ajk,
  'Bhimber': _ajk,
  'Haveli': _ajk,
  'Jhelum Valley': _ajk,
  'Kotli': _ajk,
  'Mirpur': _ajk,
  'Muzaffarabad': _ajk,
  'Neelum': _ajk,
  'Poonch': _ajk,
  'Sudhnoti': _ajk,
  'Chaman': 'Qilla Abdullah',
  'Killa Abdullah': 'Qilla Abdullah',
  'Killa Saifullah': 'Qilla Saifullah',
  'Duki': 'Loralai',
  'Harnai': 'Sibi',
  'Lehri': 'Sibi',
  'Jaffarabad': 'Jafarabad',
  'Sohbatpur': 'Jafarabad',
  'Shaheed Sikandarabad': 'Kalat',
  'Sherani': 'Zhob',
  'Washuk': 'Kharan',
  'Darel': 'Diamer',
  'Tangir': 'Diamer',
  'Diamir': 'Diamer',
  'Gupis-Yasin': 'Ghizer',
  'Rondu': 'Skardu',
  'Batagram': 'Battagram',
  'D. I. Khan': 'Dera Ismail Khan',
  'Tor Ghar': 'Mansehra',
  'Chitral Lower': 'Chitral',
  'Chitral Upper': 'Chitral',
  'Kohistan Lower': 'Kohistan',
  'Kohistan Upper': 'Kohistan',
  'Kolai Palas Kohistan': 'Kohistan',
  'Islamabad': 'Islamabad Capital Territory',
  'Chiniot': 'Jhang',
  'Leiah': 'Layyah',
  'Nankana Sahib': 'Sheikhpura',
  'Sheikhupura': 'Sheikhpura',
  'Vehari': 'Vihari',
  'Central Karachi': 'Karachi',
  'East Karachi': 'Karachi',
  'Korangi Karachi': 'Karachi',
  'Malir Karachi': 'Karachi',
  'South Karachi': 'Karachi',
  'West Karachi': 'Karachi',
  'Naushahro Feroze': 'Naushehro Feroze',
  'Shaheed Benazir Abad': 'Nawabshah',
  'Sujawal': 'Thatta',
};

/// The map district for a drought-API district name; null when the map has
/// none (e.g. Larkana, absent from the 2019 boundaries). Never a guess.
ExploreBoundary? findMapDistrict(ExploreGeography geography, String name) {
  final wanted = _key(name);
  if (wanted.isEmpty) return null;
  String? alias;
  for (final entry in mapDistrictAliases.entries) {
    if (_key(entry.key) == wanted) alias = _key(entry.value);
  }
  for (final target in [wanted, ?alias]) {
    for (final d in geography.districts) {
      if (_key(d.name) == target) return d;
    }
  }
  return null;
}

/// Pakistan map with one district filled in its risk colour and pinned.
class DistrictLocatorMap extends StatefulWidget {
  const DistrictLocatorMap({
    super.key,
    required this.district,
    this.color = AppColors.green,
    this.loader,
    this.height = 300,
  });

  final String district;
  final Color color;
  final Future<ExploreGeography> Function()? loader;
  final double height;

  @override
  State<DistrictLocatorMap> createState() => _DistrictLocatorMapState();
}

class _DistrictLocatorMapState extends State<DistrictLocatorMap> {
  late final Future<ExploreGeography> _geography =
      (widget.loader ?? const ExploreGeographyService().load)();

  @override
  Widget build(BuildContext context) => FutureBuilder<ExploreGeography>(
    future: _geography,
    builder: (context, snapshot) {
      final geography = snapshot.data;
      if (geography == null) {
        return SizedBox(
          height: snapshot.hasError ? 0 : widget.height,
          child: snapshot.hasError
              ? null
              : const Center(child: CircularProgressIndicator()),
        );
      }
      final selected = findMapDistrict(geography, widget.district);
      final name = widget.district;
      final String caption;
      if (selected == null) {
        caption = AppCopy.text(
          '$name is not on this map (older district boundaries).',
          '$name اس نقشے پر نہیں (پرانی ضلعی حدود)۔',
        );
      } else if (_key(selected.name) == _key(name)) {
        caption = AppCopy.text(
          '$name is marked on the map.',
          '$name نقشے پر نشان زد ہے۔',
        );
      } else {
        caption = AppCopy.text(
          '$name is shown within ${selected.name} (older district boundaries).',
          '$name کو ${selected.name} میں دکھایا گیا ہے (پرانی ضلعی حدود)۔',
        );
      }
      return Column(
        children: [
          Semantics(
            label: caption,
            child: SizedBox(
              height: widget.height,
              width: double.infinity,
              child: CustomPaint(
                painter: DistrictLocatorPainter(
                  geography: geography,
                  selected: selected,
                  color: widget.color,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.inkSoft),
          ),
        ],
      );
    },
  );
}

class DistrictLocatorPainter extends CustomPainter {
  const DistrictLocatorPainter({
    required this.geography,
    required this.selected,
    required this.color,
  });

  final ExploreGeography geography;
  final ExploreBoundary? selected;
  final Color color;

  static const _mapSize = Size(500, 570);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(
      size.width / _mapSize.width,
      size.height / _mapSize.height,
    );
    final offset = Offset(
      (size.width - _mapSize.width * scale) / 2,
      (size.height - _mapSize.height * scale) / 2,
    );
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.scale(scale, scale);
    final fill = Paint()..style = PaintingStyle.fill;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0xFFC9D2C3)
      ..strokeWidth = .6;
    fill.color = const Color(0xFFF6F8F2);
    for (final district in geography.districts) {
      canvas.drawPath(district.path, fill);
      canvas.drawPath(district.path, line);
    }
    line
      ..color = const Color(0xFF9FB096)
      ..strokeWidth = 1.2;
    for (final province in geography.provinces) {
      canvas.drawPath(province.path, line);
    }
    final target = selected;
    if (target != null) {
      fill.color = color;
      canvas.drawPath(target.path, fill);
      canvas.drawPath(
        target.path,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = AppColors.greenDark
          ..strokeWidth = 2 / scale,
      );
    }
    canvas.restore();
    if (target == null) return;
    // Pin drawn in screen pixels so it stays the same size on any phone.
    final tip = offset + target.center * scale;
    final head = tip - const Offset(0, 20);
    final pin = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(head.dx - 8, head.dy + 5)
      ..arcToPoint(
        Offset(head.dx + 8, head.dy + 5),
        radius: const Radius.circular(10),
        largeArc: true,
      )
      ..close();
    canvas.drawShadow(pin, Colors.black, 3, false);
    canvas.drawPath(pin, Paint()..color = AppColors.clay);
    canvas.drawCircle(head, 3.6, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant DistrictLocatorPainter old) =>
      old.geography != geography ||
      old.selected != selected ||
      old.color != color;
}
