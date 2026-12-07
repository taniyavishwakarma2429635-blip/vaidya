import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:url_launcher/url_launcher.dart';
import 'package:vaidya/theme/app_theme.dart';

enum _Status { loading, ready, error }

class _Hospital {
  final String name;
  final double lat;
  final double lng;
  final double distanceKm;
  final String? phone;
  final String? address;
  final bool emergency;

  const _Hospital({
    required this.name,
    required this.lat,
    required this.lng,
    required this.distanceKm,
    this.phone,
    this.address,
    this.emergency = false,
  });
}

class _LocationException implements Exception {
  final String message;
  final bool openSettings;
  const _LocationException(this.message, {this.openSettings = false});
}

/// ─────────────────────────────────────────────────────────────────────────
/// NEARBY HOSPITALS
///  • Gets the user's real GPS location (geolocator).
///  • Fetches hospitals within ~8 km from OpenStreetMap (Overpass API,
///    free, no API key needed).
///  • Shows them on a live map + a list sorted by distance, with
///    one-tap Call and Directions (Google Maps).
///
/// Needs: internet, location permission (already in AndroidManifest).
/// Data comes from OpenStreetMap volunteers, so phone numbers / emergency
/// info may be missing — the screen says so at the bottom.
/// ─────────────────────────────────────────────────────────────────────────
class NearbyHospitalsScreen extends StatefulWidget {
  const NearbyHospitalsScreen({super.key});

  @override
  State<NearbyHospitalsScreen> createState() => _NearbyHospitalsScreenState();
}

class _NearbyHospitalsScreenState extends State<NearbyHospitalsScreen> {
  static const int _radiusMeters = 8000;
  static const List<String> _endpoints = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
  ];

  final MapController _mapController = MapController();

  _Status _status = _Status.loading;
  String _error = '';
  bool _showSettingsButton = false;

  LatLng? _me;
  List<_Hospital> _hospitals = [];
  int _selected = -1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  // ── Data loading ──────────────────────────────────────────────────────
  Future<void> _load() async {
    setState(() {
      _status = _Status.loading;
      _error = '';
      _showSettingsButton = false;
    });

    try {
      final me = await _getLocation();
      final list = await _fetchHospitals(me);
      if (!mounted) return;
      setState(() {
        _me = me;
        _hospitals = list;
        _selected = -1;
        _status = _Status.ready;
      });
    } on _LocationException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _showSettingsButton = e.openSettings;
        _status = _Status.error;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error =
            'Could not load hospitals. Please check your internet and GPS, then try again.';
        _status = _Status.error;
      });
    }
  }

  Future<LatLng> _getLocation() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw const _LocationException(
          'Location (GPS) is turned off. Please turn it on and try again.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const _LocationException(
          'Location permission was denied. We need it to find hospitals near you.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const _LocationException(
        'Location permission is blocked. Please allow it from app settings.',
        openSettings: true,
      );
    }

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return LatLng(pos.latitude, pos.longitude);
  }

  Future<List<_Hospital>> _fetchHospitals(LatLng me) async {
    final lat = me.latitude;
    final lng = me.longitude;
    final query = '[out:json][timeout:20];'
        '(node["amenity"="hospital"](around:$_radiusMeters,$lat,$lng);'
        'way["amenity"="hospital"](around:$_radiusMeters,$lat,$lng););'
        'out center 60;';

    for (final endpoint in _endpoints) {
      try {
        final res = await http
            .post(Uri.parse(endpoint), body: {'data': query})
            .timeout(const Duration(seconds: 25));
        if (res.statusCode != 200) continue;

        final data = jsonDecode(utf8.decode(res.bodyBytes))
            as Map<String, dynamic>;
        final elements = (data['elements'] as List<dynamic>? ?? []);

        final result = <_Hospital>[];
        for (final raw in elements) {
          final e = raw as Map<String, dynamic>;

          double? hLat;
          double? hLng;
          if (e['lat'] is num && e['lon'] is num) {
            hLat = (e['lat'] as num).toDouble();
            hLng = (e['lon'] as num).toDouble();
          } else if (e['center'] is Map) {
            final c = e['center'] as Map;
            if (c['lat'] is num && c['lon'] is num) {
              hLat = (c['lat'] as num).toDouble();
              hLng = (c['lon'] as num).toDouble();
            }
          }
          if (hLat == null || hLng == null) continue;

          final tags = <String, dynamic>{};
          if (e['tags'] is Map) {
            (e['tags'] as Map).forEach((k, v) => tags[k.toString()] = v);
          }

          final name = (tags['name'] ?? tags['name:en'] ?? 'Hospital').toString();

          String? phone = (tags['phone'] ?? tags['contact:phone'])?.toString();
          if (phone != null) {
            phone = phone.split(';').first.trim();
            if (phone.isEmpty) phone = null;
          }

          final addressParts = <String>[
            (tags['addr:housename'] ?? '').toString(),
            (tags['addr:street'] ?? '').toString(),
            (tags['addr:suburb'] ?? '').toString(),
            (tags['addr:city'] ?? '').toString(),
          ].where((s) => s.trim().isNotEmpty).toList();

          final meters = Geolocator.distanceBetween(lat, lng, hLat, hLng);

          result.add(_Hospital(
            name: name,
            lat: hLat,
            lng: hLng,
            distanceKm: meters / 1000,
            phone: phone,
            address: addressParts.isEmpty ? null : addressParts.join(', '),
            emergency: tags['emergency'] == 'yes',
          ));
        }

        result.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
        return result.take(20).toList();
      } catch (_) {
        // Try the next server.
      }
    }
    throw Exception('Hospital search failed');
  }

  // ── Actions ───────────────────────────────────────────────────────────
  void _select(int index) {
    setState(() => _selected = index);
    final h = _hospitals[index];
    _mapController.move(LatLng(h.lat, h.lng), 15);
  }

  Future<void> _open(Uri uri) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) _toast('Could not open this on your phone.');
    } catch (_) {
      _toast('Could not open this on your phone.');
    }
  }

  void _call(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
    _open(Uri(scheme: 'tel', path: cleaned));
  }

  void _directions(_Hospital h) {
    _open(Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=${h.lat},${h.lng}'));
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // ── Build ─────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VaidyaAppColors.offWhite,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: VaidyaAppColors.surfaceWhite,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                      color: VaidyaAppColors.deepTeal.withOpacity(0.08),
                      blurRadius: 8),
                ],
              ),
              child: const Icon(Icons.arrow_back,
                  color: VaidyaAppColors.textPrimary, size: 16),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text('Nearby Hospitals',
                style: Theme.of(context).textTheme.titleLarge),
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded,
                color: VaidyaAppColors.deepTeal),
            onPressed: _status == _Status.loading ? null : _load,
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (_status) {
      case _Status.loading:
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: VaidyaAppColors.deepTeal),
              SizedBox(height: 16),
              Text('Finding hospitals near you...',
                  style: TextStyle(color: Colors.black54)),
            ],
          ),
        );
      case _Status.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_off_rounded,
                    size: 44, color: VaidyaAppColors.error),
                const SizedBox(height: 14),
                Text(_error,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black87)),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Try again'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VaidyaAppColors.deepTeal,
                    foregroundColor: Colors.white,
                  ),
                ),
                if (_showSettingsButton) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Geolocator.openAppSettings(),
                    child: const Text('Open app settings'),
                  ),
                ],
              ],
            ),
          ),
        );
      case _Status.ready:
        return _buildReady();
    }
  }

  Widget _buildReady() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
          child: _buildMap(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _hospitals.isEmpty
                      ? 'No hospitals found'
                      : '${_hospitals.length} hospitals within ${_radiusMeters ~/ 1000} km',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: VaidyaAppColors.textPrimary),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _call('112'),
                icon: const Icon(Icons.phone_in_talk_rounded, size: 16),
                label: const Text('Emergency 112'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: VaidyaAppColors.error,
                  side: const BorderSide(color: VaidyaAppColors.error),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  textStyle: const TextStyle(
                      fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _hospitals.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(28),
                    child: Text(
                      'No hospitals were found near your location on the map data. '
                      'In an emergency, call 112.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: _hospitals.length + 1,
                  itemBuilder: (context, index) {
                    if (index == _hospitals.length) {
                      return const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text(
                          'Map data from OpenStreetMap. Phone numbers and '
                          'emergency info may be missing or outdated — please '
                          'call ahead to confirm.',
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(fontSize: 11, color: Colors.black45),
                        ),
                      );
                    }
                    return _buildHospitalCard(index);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildMap() {
    final me = _me!;
    return SizedBox(
      height: 240,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(initialCenter: me, initialZoom: 13.5),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.vaidya.app',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: me,
                      width: 36,
                      height: 36,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E88E5),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 6),
                          ],
                        ),
                      ),
                    ),
                    for (var i = 0; i < _hospitals.length; i++)
                      Marker(
                        point: LatLng(_hospitals[i].lat, _hospitals[i].lng),
                        width: i == _selected ? 46 : 36,
                        height: i == _selected ? 46 : 36,
                        child: GestureDetector(
                          onTap: () => _select(i),
                          child: Container(
                            decoration: BoxDecoration(
                              color: i == _selected
                                  ? VaidyaAppColors.error
                                  : Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: VaidyaAppColors.error, width: 2),
                              boxShadow: const [
                                BoxShadow(color: Colors.black26, blurRadius: 6),
                              ],
                            ),
                            child: Icon(
                              Icons.local_hospital_rounded,
                              size: i == _selected ? 24 : 18,
                              color: i == _selected
                                  ? Colors.white
                                  : VaidyaAppColors.error,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            Positioned(
              right: 6,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                color: Colors.white70,
                child: const Text('© OpenStreetMap contributors',
                    style: TextStyle(fontSize: 9, color: Colors.black87)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHospitalCard(int index) {
    final h = _hospitals[index];
    final selected = index == _selected;

    return GestureDetector(
      onTap: () => _select(index),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? VaidyaAppColors.deepTeal : Colors.transparent,
            width: 1.6,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: VaidyaAppColors.error.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.local_hospital_rounded,
                      color: VaidyaAppColors.error, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        h.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: VaidyaAppColors.textPrimary),
                      ),
                      if (h.address != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          h.address!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11.5,
                              color: VaidyaAppColors.textSecondary),
                        ),
                      ],
                      if (h.emergency) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: VaidyaAppColors.emerald.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Emergency dept.',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: VaidyaAppColors.emerald),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: VaidyaAppColors.deepTeal.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${h.distanceKm.toStringAsFixed(1)} km',
                    style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: VaidyaAppColors.deepTeal),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (h.phone != null) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _call(h.phone!),
                      icon: const Icon(Icons.call_rounded, size: 16),
                      label: const Text('Call'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: VaidyaAppColors.deepTeal,
                        side: const BorderSide(color: VaidyaAppColors.deepTeal),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _directions(h),
                    icon: const Icon(Icons.directions_rounded, size: 16),
                    label: const Text('Directions'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: VaidyaAppColors.deepTeal,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}