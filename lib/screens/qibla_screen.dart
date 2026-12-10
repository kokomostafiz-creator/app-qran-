import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';

import '../app_settings.dart';
import '../theme/app_theme.dart';

const _kaabaLat = 21.4225;
const _kaabaLng = 39.8262;

/// Great-circle bearing from (lat, lng) to the Kaaba, in degrees clockwise from true north.
double qiblaBearing(double lat, double lng) {
  final phi1 = lat * math.pi / 180;
  final phi2 = _kaabaLat * math.pi / 180;
  final dLambda = (_kaabaLng - lng) * math.pi / 180;
  final y = math.sin(dLambda) * math.cos(phi2);
  final x = math.cos(phi1) * math.sin(phi2) -
      math.sin(phi1) * math.cos(phi2) * math.cos(dLambda);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  double? _bearing;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _locate();
  }

  Future<void> _locate() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) setState(() => _error = 'service');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() => _error = permission == LocationPermission.deniedForever
              ? 'deniedForever'
              : 'denied');
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.medium),
      ).timeout(const Duration(seconds: 15));
      if (!mounted) return;
      setState(() {
        _bearing = qiblaBearing(pos.latitude, pos.longitude);
        _error = null;
      });
    } on Exception catch (error) {
      if (mounted) {
        setState(
            () => _error = error is TimeoutException ? 'timeout' : 'failed');
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'failed');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _errorText(bool english) {
    switch (_error) {
      case 'denied':
        return english
            ? 'Location permission is needed to find the Qibla.'
            : 'نحتاج إذن الموقع عشان نحدد اتجاه القبلة.';
      case 'deniedForever':
        return english
            ? 'Allow location access in app settings to find the Qibla.'
            : 'اسمح للتطبيق باستخدام الموقع من إعدادات الجهاز لتحديد القبلة.';
      case 'service':
        return english
            ? 'Turn on location services and try again.'
            : 'فعّل خدمة الموقع وجرب تاني.';
      case 'timeout':
        return english
            ? 'Finding your location took too long. Move to an open area and retry.'
            : 'تحديد الموقع اتأخر. جرّب في مكان مفتوح أو أعد المحاولة.';
      default:
        return english ? 'Could not get your location.' : 'تعذّر تحديد موقعك.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final english = SettingsScope.of(context).isEnglish;

    return Scaffold(
      appBar: AppBar(title: Text(english ? 'Qibla' : 'القبلة')),
      body: Center(
        child: _loading
            ? const CircularProgressIndicator()
            : _error != null
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_errorText(english), textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _locate,
                          icon: const Icon(Icons.refresh),
                          label: Text(english ? 'Try again' : 'إعادة المحاولة'),
                        ),
                        if (_error == 'service' ||
                            _error == 'deniedForever') ...[
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: _error == 'service'
                                ? Geolocator.openLocationSettings
                                : Geolocator.openAppSettings,
                            icon: const Icon(Icons.settings_outlined),
                            label: Text(
                                english ? 'Open settings' : 'فتح الإعدادات'),
                          ),
                        ],
                      ],
                    ),
                  )
                : _bearing == null
                    ? const CircularProgressIndicator()
                    : StreamBuilder<CompassEvent>(
                        stream: FlutterCompass.events,
                        builder: (context, snap) {
                          final heading = snap.data?.heading;
                          if (heading == null) {
                            return Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                english
                                    ? 'This device has no compass sensor.'
                                    : 'الجهاز ده مفيهوش حساس بوصلة.',
                                textAlign: TextAlign.center,
                              ),
                            );
                          }
                          return _dial(heading, english);
                        },
                      ),
      ),
    );
  }

  Widget _dial(double heading, bool english) {
    final bearing = _bearing!;
    // Signed difference: positive means turn right, negative means turn left.
    final diff = ((bearing - heading + 540) % 360) - 180;
    final aligned = diff.abs() < 5;
    final gold = AppColors.gold;
    final ink = Theme.of(context).colorScheme.onSurface;

    final String hint;
    if (aligned) {
      hint = english ? 'You are facing the Qibla' : 'أنت متجه للقبلة';
    } else {
      final side =
          diff > 0 ? (english ? 'right' : 'يمين') : (english ? 'left' : 'يسار');
      hint = english
          ? 'Turn $side ${diff.abs().round()}°'
          : 'لف ${diff.abs().round()}° ${side == 'يمين' ? 'لليمين' : 'لليسار'}';
    }

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 280,
            height: 280,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // The dial turns so that North always points to real north.
                Transform.rotate(
                  angle: -heading * math.pi / 180,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 280,
                        height: 280,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: gold, width: 2),
                        ),
                      ),
                      Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            english ? 'N' : 'ش',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.red,
                                fontSize: 18),
                          ),
                        ),
                      ),
                      // Kaaba marker at the bearing from north.
                      Transform.rotate(
                        angle: bearing * math.pi / 180,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 22),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.location_on, color: gold, size: 34),
                                Text(english ? 'Qibla' : 'القبلة',
                                    style: TextStyle(
                                        color: ink,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Fixed marker at the top: the direction the phone is pointing.
                Align(
                  alignment: Alignment.topCenter,
                  child: Icon(
                    Icons.arrow_drop_up,
                    size: 48,
                    color: aligned ? Colors.green : ink,
                  ),
                ),
                Icon(Icons.circle,
                    size: 10, color: aligned ? Colors.green : ink),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hint,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: aligned ? Colors.green : ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${bearing.round()}° ${english ? 'from north' : 'من الشمال'}',
            style: TextStyle(color: ink.withValues(alpha: 0.7)),
          ),
        ],
      ),
    );
  }
}
