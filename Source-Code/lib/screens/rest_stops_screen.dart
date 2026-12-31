import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/location_service.dart';
import '../services/rest_stop_service.dart';
import '../theme/app_theme.dart';
import '../widgets/safety_status_card.dart';

/// Rest-stop discovery screen using [LocationService] and [RestStopService]
/// to show nearby fuel stations, parking areas, and rest facilities.
class RestStopsScreen extends StatefulWidget {
  const RestStopsScreen({super.key});

  @override
  State<RestStopsScreen> createState() => _RestStopsScreenState();
}

class _RestStopsScreenState extends State<RestStopsScreen> {
  final LocationService _locationService = LocationService();
  final RestStopService _restStopService = RestStopService();

  @override
  void initState() {
    super.initState();
    _loadNearby();
  }

  Future<void> _loadNearby() async {
    if (!_locationService.hasLocation) {
      await _locationService.fetchCurrentLocation();
    }
    if (_locationService.hasLocation) {
      await _restStopService.fetchNearby(
        latitude: _locationService.latitude!,
        longitude: _locationService.longitude!,
      );
    }
  }

  Future<void> _openDirections(RestStop stop) async {
    final uri = Uri.parse(
      'https://www.openstreetmap.org/?mlat=${stop.latitude}&mlon=${stop.longitude}#map=16/${stop.latitude}/${stop.longitude}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  void dispose() {
    _locationService.dispose();
    _restStopService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safety = Theme.of(context).extension<SafetyColors>()!;

    return ListenableBuilder(
      listenable: Listenable.merge([_locationService, _restStopService]),
      builder: (context, _) {
        final hasLoc = _locationService.hasLocation;
        final stops = _restStopService.restStops;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SafetyStatusCard(
              title: 'REST-STOP DISCOVERY',
              value: hasLoc
                  ? '${stops.length} Nearby Facilities'
                  : 'Location Needed',
              subtitle: hasLoc
                  ? 'Freshness: ${_locationService.freshnessLabel()} • ${_locationService.latitude!.toStringAsFixed(4)}, ${_locationService.longitude!.toStringAsFixed(4)}'
                  : (_locationService.errorMessage ??
                      'Enable GPS or use manual location'),
              icon: Icons.local_parking_rounded,
              accentColor: hasLoc ? safety.safe : safety.warning,
              onTap: _loadNearby,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: _restStopService.isLoading ? null : _loadNearby,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Refresh Nearby'),
                ),
                if (!hasLoc)
                  OutlinedButton.icon(
                    onPressed: () {
                      _locationService.setManualLocation(
                        11.0168,
                        76.9558,
                        label: 'Sample City',
                      );
                      _loadNearby();
                    },
                    icon: const Icon(Icons.edit_location_alt_rounded),
                    label: const Text('Use Manual Fallback'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (_restStopService.isLoading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_restStopService.errorMessage != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(_restStopService.errorMessage!),
                ),
              )
            else if (hasLoc && stops.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'No fuel stations, parking areas, or rest facilities found within 10 km.',
                  ),
                ),
              )
            else
              ...stops.map(
                (stop) => Card(
                  child: ListTile(
                    leading: Icon(
                      stop.category == 'Fuel Station'
                          ? Icons.local_gas_station_rounded
                          : Icons.local_parking_rounded,
                      color: safety.info,
                    ),
                    title: Text(stop.name),
                    subtitle: Text(
                      '${stop.category} • ${stop.distanceKm.toStringAsFixed(2)} km\n'
                      '${stop.latitude.toStringAsFixed(4)}, ${stop.longitude.toStringAsFixed(4)}'
                      '${stop.details != null ? '\n${stop.details}' : ''}',
                    ),
                    isThreeLine: true,
                    trailing: IconButton(
                      tooltip: 'Open in Maps',
                      icon: const Icon(Icons.directions_rounded),
                      onPressed: () => _openDirections(stop),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
