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
  GoogleMapController? _mapController;
  GasStation? _selectedGasStation;
  EvStation? _selectedEvStation;

  @override
  void initState() {
    super.initState();
    _center = widget.userLocation;
    _loadMapStyle();
    _loadMarkerIcons();
  }

  Future<void> _loadMapStyle() async {
    _mapStyle = await rootBundle.loadString('assets/map_style.json');
    if (_mapController != null && _mapStyle != null) {
      _mapController!.setMapStyle(_mapStyle);
    }
    setState(() {});
  }

  Future<void> _loadMarkerIcons() async {
    _fuelIcon = await BitmapDescriptor.asset(
      const ImageConfiguration(size: Size(40, 40)),
      'assets/markers/ic_fuel_marker.png',
    );
    _evIcon = await BitmapDescriptor.asset(
      const ImageConfiguration(size: Size(40, 40)),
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
          onTap: () => _selectGasStation(station),
        ),
      );
    }

    for (final station in widget.evStations) {
      _markers.add(
        Marker(
          markerId: MarkerId('ev_${station.ocmId}'),
          position: LatLng(station.latitudine, station.longitudine),
          icon: _evIcon,
          onTap: () => _selectEvStation(station),
        ),
      );
    }

    setState(() {});
  }

  void _selectGasStation(GasStation station) {
    setState(() {
      _selectedGasStation = station;
      _selectedEvStation = null;
    });
  }

  void _selectEvStation(EvStation station) {
    setState(() {
      _selectedEvStation = station;
      _selectedGasStation = null;
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedGasStation = null;
      _selectedEvStation = null;
    });
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    if (_mapStyle != null) {
      controller.setMapStyle(_mapStyle);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            onMapCreated: _onMapCreated,
            onTap: (_) => _clearSelection(),
            initialCameraPosition: CameraPosition(target: _center, zoom: 13.0),
            zoomControlsEnabled: false,
            markers: _markers,
          ),
          if (_selectedGasStation != null || _selectedEvStation != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: _buildSelectedCard(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSelectedCard() {
    if (_selectedGasStation != null) {
      final station = _selectedGasStation!;
      return _StationCard(
        title: station.bandiera ?? 'Stazione',
        subtitle:
            '${station.indirizzo ?? ''}${station.comune != null ? ', ${station.comune}' : ''}',
        price: station.bestPriceLabel,
        color: const Color(0xFF092E23),
        accentColor: const Color(0xFFE0FF1A),
      );
    }

    final station = _selectedEvStation!;
    return _StationCard(
      title: station.nome ?? station.operatoreNome ?? 'Colonnina EV',
      subtitle:
          '${station.indirizzo ?? ''}${station.comune != null ? ', ${station.comune}' : ''}',
      price: station.numPunti != null ? '${station.numPunti} prese' : 'N/D',
      color: const Color(0xFF0B101E),
      accentColor: const Color(0xFF00FFCC),
    );
  }
}

class _StationCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String price;
  final Color color;
  final Color accentColor;

  const _StationCard({
    required this.title,
    required this.subtitle,
    required this.price,
    required this.color,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(24),
      elevation: 12,
      color: color,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontFamily: 'Chakra Petch',
                color: accentColor,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                fontFamily: 'Chakra Petch',
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              price,
              style: TextStyle(
                fontFamily: 'Chakra Petch',
                color: accentColor,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
