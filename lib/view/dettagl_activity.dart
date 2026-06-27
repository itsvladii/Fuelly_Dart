import 'package:flutter/material.dart';
import '../models/gas_station.dart';
import '../models/ev_station.dart';
import 'package:flutter_svg/flutter_svg.dart';

class StationDetailScreen extends StatelessWidget {
  final GasStation? gasStation;
  final EvStation? evStation;

  const StationDetailScreen({super.key, this.gasStation, this.evStation})
    : assert(
        gasStation != null || evStation != null,
        'Devi passare almeno un gasStation o un evStation',
      );

  // Helper per capire in che modalità siamo
  bool get isGas => gasStation != null;

  @override
  Widget build(BuildContext context) {
    // --- STILI DINAMICI IN BASE AL TIPO DI STAZIONE ---
    final Color headerColor = isGas
        ? const Color(0xFF092E23)
        : const Color(0xFF0B101E);
    final Color accentColor = isGas
        ? const Color(0xFFE0FF1A)
        : const Color(0xFF00FFCC);

    // --- DATI DINAMICI ---
    String title;
    if (isGas) {
      title = gasStation!.bandiera ?? 'Stazione Sconosciuta';
    } else {
      // Per le EV uniamo nome e operatore
      final nome = evStation!.nome;
      final operatore = evStation!.operatoreNome;
      if (nome != null && operatore != null) {
        title = '$nome | $operatore';
      } else {
        title = nome ?? operatore ?? 'Colonnina EV';
      }
    }

    final String address = isGas
        ? (gasStation!.indirizzo ?? '')
        : (evStation!.indirizzo ?? '');
    final String city = isGas
        ? (gasStation!.comune ?? '')
        : (evStation!.comune ?? '');
    final String? logoAsset = isGas
        ? gasStation!.logoAsset
        : evStation!.logoAsset;

    return DefaultTabController(
      length: 3, // Numero di tab (Prezzi/Ricarica, Recensioni, Info)
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: headerColor,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.share, color: Colors.white),
              onPressed: () {
                /* TODO: Condivisione */
              },
            ),
            IconButton(
              icon: const Icon(Icons.bookmark_border, color: Colors.white),
              onPressed: () {
                /* TODO: Salvataggio */
              },
            ),
          ],
        ),
        body: Column(
          children: [
            // --- HEADER DINAMICO ---
            Container(
              color: headerColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Aggiunto Padding solo alla parte superiore (Testi e Logo)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: TextStyle(
                                  color: accentColor,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${city.toUpperCase()}\n$address',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '9,9 km', // TODO: placeholder, da inserire i dati effettivi
                                style: TextStyle(
                                  color: accentColor,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (logoAsset != null)
                          Container(
                            width: 90,
                            height: 60,
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            alignment: Alignment.centerRight,
                            child: logoAsset.endsWith('.svg')
                                ? SvgPicture.asset(
                                    logoAsset,
                                    fit: BoxFit
                                        .contain, // Adatta l'SVG allo spazio
                                    placeholderBuilder: (context) => Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white10,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  )
                                : Image.asset(logoAsset, fit: BoxFit.contain),
                          ),
                      ],
                    ),
                  ),

                  // --- TAB BAR ---
                  // Adesso è libera di toccare il fondo del Container verde
                  TabBar(
                    indicatorColor: accentColor,
                    indicatorWeight: 3,
                    indicatorSize: TabBarIndicatorSize
                        .tab, // Allarga la linea sotto al testo
                    labelColor: accentColor,
                    unselectedLabelColor: Colors.white54,
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    tabs: const [
                      Tab(text: 'PREZZI'),
                      Tab(text: 'RECENSIONI'),
                      Tab(text: 'INFO'),
                    ],
                  ),
                ],
              ),
            ),

            // --- CORPO DELLA SCHERMATA (TAB VIEWS) ---
            Expanded(
              child: TabBarView(
                children: [
                  // 1. TAB CONTENUTI DINAMICI (Benzina o EV)
                  isGas
                      ? _GasPricesList(
                          station: gasStation!,
                          accentColor: accentColor,
                        )
                      : _EvConnectorsList(station: evStation!),

                  // 2. TAB RECENSIONI
                  const Center(child: Text('Recensioni (TBD)')),

                  // 3. TAB INFO
                  const Center(child: Text('Info (TBD)')),
                ],
              ),
            ),
          ],
        ),

        // --- BOTTONE FISSO IN BASSO ---
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  /* TODO: Navigazione */
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: isGas
                      ? const Color(0xFF092E23)
                      : Colors.black, // Testo scuro
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Ottieni indicazioni',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// WIDGET SPECIFICO PER I BENZINAI
// ==========================================
class _GasPricesList extends StatefulWidget {
  final GasStation station;
  final Color accentColor;

  const _GasPricesList({required this.station, required this.accentColor});

  @override
  State<_GasPricesList> createState() => _GasPricesListState();
}

class _GasPricesListState extends State<_GasPricesList> {
  bool _isSelfService = true;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'POMPE DISPONIBILI',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              Row(
                children: [
                  const Text(
                    'Self-Service',
                    style: TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(width: 8),
                  Switch(
                    value: _isSelfService,
                    onChanged: (val) => setState(() => _isSelfService = val),
                    activeColor: Colors.black,
                    activeTrackColor: widget.accentColor,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (widget.station.prezzoBenzina != null)
            _buildGasCard(
              'Benzina',
              widget.station.prezzoBenzina!,
              '+0,006',
              true,
            ),
          if (widget.station.prezzoDiesel != null)
            _buildGasCard(
              'Gasolio',
              widget.station.prezzoDiesel!,
              '+0,019',
              true,
            ),
          if (widget.station.prezzoMetano != null)
            _buildGasCard(
              'Metano',
              widget.station.prezzoMetano!,
              '-0,002',
              false,
            ),
          if (widget.station.prezzoGpl != null)
            _buildGasCard('GPL', widget.station.prezzoGpl!, '=0,000', null),
        ],
      ),
    );
  }

  Widget _buildGasCard(
    String name,
    double price,
    String trend,
    bool? isIncrease,
  ) {
    Color trendColor = isIncrease == true
        ? Colors.red
        : (isIncrease == false ? Colors.green : Colors.grey);
    IconData? trendIcon = isIncrease == true
        ? Icons.arrow_drop_up
        : (isIncrease == false ? Icons.arrow_drop_down : null);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.local_gas_station,
            color: Color(0xFF092E23),
            size: 30,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(fontSize: 14, color: Colors.black54),
                ),
                Text(
                  '${price.toStringAsFixed(3)} €',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          if (trendIcon != null) Icon(trendIcon, color: trendColor, size: 20),
          Text(
            trend,
            style: TextStyle(
              color: trendColor,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// WIDGET SPECIFICO PER LE COLONNINE EV
// ==========================================
class _EvConnectorsList extends StatelessWidget {
  final EvStation station;

  const _EvConnectorsList({required this.station});

  @override
  Widget build(BuildContext context) {
    if (station.connettori.isEmpty) {
      return const Center(child: Text('Nessun connettore disponibile'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'INFO RICARICA',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 16),
          ...station.connettori.map(
            (connector) => _buildConnectorCard(connector),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectorCard(EvConnector connector) {
    final bool isOperativa =
        connector.stato?.toLowerCase() == 'operativa' ||
        connector.stato?.toLowerCase() == 'available';
    final Color statusColor = isOperativa ? Colors.green : Colors.grey;

    IconData iconData = Icons.electrical_services;
    if (connector.tipo != null) {
      if (connector.tipo!.toLowerCase().contains('type 2'))
        iconData = Icons.ev_station;
      if (connector.tipo!.toLowerCase().contains('type 3a'))
        iconData = Icons.bolt;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(iconData, color: const Color(0xFF0B101E), size: 30),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  connector.tipo ?? 'Connettore Sconosciuto',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${connector.potenzaKw != null ? '${connector.potenzaKw} kW • ' : ''}x${connector.quantita ?? 1}',
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Icon(Icons.circle, color: statusColor, size: 10),
              const SizedBox(height: 4),
              Text(
                (connector.stato ?? 'Sconosciuto').toUpperCase(),
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
