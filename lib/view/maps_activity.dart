import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../models/ev_station.dart';
import '../models/gas_station.dart';

class MapsActivity extends StatefulWidget {
  final List<GasStation> gasStations;
  final List<EvStation> evStations;
  final LatLng userLocation;

  const MapsActivity({
    super.key,
    required this.gasStations,
    required this.evStations,
    required this.userLocation,
  });

  @override
  State<MapsActivity> createState() => _MapsActivityState();
}

class _MapsActivityState extends State<MapsActivity> {
  final Set<Marker> _markers = {};
  late final LatLng _center;
  late BitmapDescriptor _fuelIcon;
  late BitmapDescriptor _evIcon;
  String? _mapStyle;

  @override
  void initState() {
    super.initState();
    _center = widget.userLocation;
    _loadMapStyle();
    _loadMarkerIcons();
  }

  Future<void> _loadMapStyle() async {
    _mapStyle = await rootBundle.loadString('assets/map_style.json');
    setState(() {});
  }

  Future<void> _loadMarkerIcons() async {
    _fuelIcon = await BitmapDescriptor.asset(
      const ImageConfiguration(size: Size(50, 50)),
      'assets/markers/ic_fuel_marker.png',
    );
    _evIcon = await BitmapDescriptor.asset(
      const ImageConfiguration(size: Size(50, 50)),
      'assets/markers/ic_ev_marker.png',
    );
    _buildMarkers();
  }

  void _buildMarkers() {
    _markers.clear();

    for (final station in widget.gasStations) {
      _markers.add(
        Marker(
          markerId: MarkerId('gas_${station.idImpianto}'),
          position: LatLng(station.latitudine, station.longitudine),
          icon: _fuelIcon,
        ),
      );
    }

    for (final station in widget.evStations) {
      _markers.add(
        Marker(
          markerId: MarkerId('ev_${station.ocmId}'),
          position: LatLng(station.latitudine, station.longitudine),
          icon: _evIcon,
        ),
      );
    }

    setState(() {});
  }

  void _onMapCreated(GoogleMapController controller) {
    if (_mapStyle != null) {
      controller.setMapStyle(_mapStyle);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GoogleMap(
        onMapCreated: _onMapCreated,
        initialCameraPosition: CameraPosition(target: _center, zoom: 13.0),
        markers: _markers,
      ),
    );
  }
}
