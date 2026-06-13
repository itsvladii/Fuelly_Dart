import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/gas_station.dart';
import '../models/ev_station.dart';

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
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};

  late final LatLng _center;
  String? _mapStyle;

  bool _showGas = true;
  bool _showEv = true;

  @override
  void initState() {
    super.initState();
    _center = widget.userLocation;
    _loadMapStyle();
    _buildMarkers();
  }

  Future<void> _loadMapStyle() async {
    final style = await rootBundle.loadString('assets/map_style.json');
    _mapStyle = style;
    if (_mapController != null) {
      _mapController!.setMapStyle(_mapStyle);
    }
  }

  void _buildMarkers() {
    _markers.clear();

    if (_showGas) {
      for (final station in widget.gasStations) {
        _markers.add(
          Marker(
            markerId: MarkerId('gas_${station.idImpianto}'),
            position: LatLng(station.latitudine, station.longitudine),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueGreen,
            ),
            infoWindow: InfoWindow(
              title:
                  [
                    station.bandiera,
                    station.gestore,
                  ].where((s) => s != null && s.isNotEmpty).join(' · ').isEmpty
                  ? 'Stazione'
                  : [
                      station.bandiera,
                      station.gestore,
                    ].where((s) => s != null && s.isNotEmpty).join(' · '),
              snippet: station.bestPriceLabel,
              onTap: () => _showGasBottomSheet(station),
            ),
          ),
        );
      }
    }

    if (_showEv) {
      for (final station in widget.evStations) {
        final maxKw = station.maxPotenzaKw;
        final snippet = [
          if (station.numPunti != null) '${station.numPunti} punti',
          if (maxKw != null) 'max ${maxKw.toStringAsFixed(0)} kW',
        ].join(' · ');

        _markers.add(
          Marker(
            markerId: MarkerId('ev_${station.ocmId}'),
            position: LatLng(station.latitudine, station.longitudine),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueAzure,
            ),
            infoWindow: InfoWindow(
              title:
                  '🔌 ${station.nome ?? station.operatoreNome ?? 'Colonnina EV'}',
              snippet: snippet.isEmpty ? 'EV' : snippet,
              onTap: () => _showEvBottomSheet(station),
            ),
          ),
        );
      }
    }

    setState(() {});
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    if (_mapStyle != null) {
      _mapController!.setMapStyle(_mapStyle);
    }
  }

  void _toggleGasMarkers() {
    setState(() {
      _showGas = !_showGas;
      _buildMarkers();
    });
  }

  void _toggleEvMarkers() {
    setState(() {
      _showEv = !_showEv;
      _buildMarkers();
    });
  }

  void _showGasBottomSheet(GasStation station) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color.fromRGBO(11, 61, 46, 1),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color.fromRGBO(223, 255, 0, 1).withOpacity(0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              [
                station.bandiera,
                station.gestore,
              ].where((s) => s != null && s.isNotEmpty).join(' · '),
              style: const TextStyle(
                color: Color.fromRGBO(223, 255, 0, 1),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (station.indirizzo != null) ...[
              const SizedBox(height: 4),
              Text(
                '${station.indirizzo}, ${station.comune ?? ''}',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 13,
                ),
              ),
            ],
            const SizedBox(height: 16),
            _PriceRow(label: 'Benzina (self)', value: station.prezzoBenzina),
            _PriceRow(label: 'Diesel (self)', value: station.prezzoDiesel),
            _PriceRow(label: 'Metano', value: station.prezzoMetano),
            _PriceRow(label: 'GPL', value: station.prezzoGpl),
          ],
        ),
      ),
    );
  }

  void _showEvBottomSheet(EvStation station) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0D2B45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.blueAccent.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              station.nome ?? station.operatoreNome ?? 'Colonnina EV',
              style: const TextStyle(
                color: Colors.lightBlueAccent,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (station.indirizzo != null) ...[
              const SizedBox(height: 4),
              Text(
                '${station.indirizzo}, ${station.comune ?? ''}',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 13,
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (station.connettori.isNotEmpty) ...[
              Text(
                'Connettori',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 12,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              ...station.connettori.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.electric_bolt,
                        color: Colors.lightBlueAccent,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          [
                            c.tipo ?? 'N/D',
                            if (c.potenzaKw != null)
                              '${c.potenzaKw!.toStringAsFixed(0)} kW',
                            if (c.corrente != null) c.corrente!,
                            if (c.quantita != null) '×${c.quantita}',
                          ].join(' · '),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GoogleMap(
        onMapCreated: _onMapCreated,
        initialCameraPosition: CameraPosition(target: _center, zoom: 13.0),
        markers: _markers,
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'gas_toggle',
            backgroundColor: _showGas ? Colors.green : Colors.grey,
            onPressed: _toggleGasMarkers,
            child: const Icon(Icons.local_gas_station),
          ),
          const SizedBox(height: 16),
          FloatingActionButton(
            heroTag: 'ev_toggle',
            backgroundColor: _showEv ? Colors.blue : Colors.grey,
            onPressed: _toggleEvMarkers,
            child: const Icon(Icons.electric_car),
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final double? value;

  const _PriceRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 13,
            ),
          ),
          Text(
            value != null ? '€${value!.toStringAsFixed(3)}' : 'N/D',
            style: const TextStyle(
              color: Color.fromRGBO(223, 255, 0, 1),
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
