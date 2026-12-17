import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../api/device_location.dart';
import '../api/locations.dart';
import 'strings.dart';

class PickedLocation {
  const PickedLocation(this.latitude, this.longitude, this.district);
  final double latitude;
  final double longitude;
  final District? district;
}

/// Tap the map to put the farm's pin, or use the phone's GPS. The nearest
/// AgriWatch district is shown and returned with the point.
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key, required this.language, this.initial});

  final ValueNotifier<String> language;
  final LatLng? initial;

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  static const _pakistanCentre = LatLng(30.4, 69.3);
  final _map = MapController();
  late LatLng? _point = widget.initial;
  DistrictCatalog? _catalog;
  bool _locating = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    DistrictCatalog.load()
        .then((c) {
          if (mounted) setState(() => _catalog = c);
        })
        .catchError((Object _) {});
  }

  District? get _district {
    final p = _point;
    return p == null ? null : _catalog?.nearest(p.latitude, p.longitude);
  }

  void _select(LatLng point, S s) {
    if (!insidePakistan(point.latitude, point.longitude)) {
      setState(() => _message = s.t('outside_pakistan'));
      return;
    }
    setState(() {
      _point = point;
      _message = null;
    });
  }

  Future<void> _useMyLocation(S s) async {
    setState(() {
      _locating = true;
      _message = null;
    });
    final position = await currentPosition();
    if (!mounted) return;
    setState(() => _locating = false);
    if (position == null) {
      setState(() => _message = s.t('location_unavailable'));
      return;
    }
    final point = LatLng(position.latitude, position.longitude);
    _select(point, s);
    if (_point == point) _map.move(point, 13);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: widget.language,
      builder: (context, lang, _) {
        final s = S(lang);
        final point = _point;
        final district = _district;
        return Directionality(
          textDirection: s.direction,
          child: Scaffold(
            appBar: AppBar(title: Text(s.t('farm_location'))),
            body: Stack(
              children: [
                FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    initialCenter: point ?? _pakistanCentre,
                    initialZoom: point == null ? 5 : 12,
                    minZoom: 4,
                    maxZoom: 18,
                    onTap: (_, tapped) => _select(tapped, s),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.agriwatch',
                    ),
                    if (point != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: point,
                            width: 44,
                            height: 44,
                            alignment: Alignment.topCenter,
                            child: const Icon(
                              Icons.location_pin,
                              size: 44,
                              color: Color(0xFFC62828),
                            ),
                          ),
                        ],
                      ),
                    SimpleAttributionLayer.singleLink(
                      text: '© OpenStreetMap contributors',
                    ),
                  ],
                ),
                PositionedDirectional(
                  top: 12,
                  start: 12,
                  end: 12,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Text(s.t('tap_map_hint')),
                    ),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_message != null) ...[
                      Text(
                        _message!,
                        style: const TextStyle(color: Color(0xFFC62828)),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (point != null) ...[
                      Text(
                        district == null
                            ? s.t('district')
                            : '${s.t('district')}: ${district.name}, ${district.province}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}',
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 10),
                    ],
                    OutlinedButton.icon(
                      onPressed: _locating ? null : () => _useMyLocation(s),
                      icon: _locating
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                      label: Text(s.t('use_my_location')),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: point == null
                          ? null
                          : () => Navigator.of(context).pop(
                              PickedLocation(
                                point.latitude,
                                point.longitude,
                                district,
                              ),
                            ),
                      child: Text(s.t('confirm_location')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
