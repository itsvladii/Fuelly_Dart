import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/ev_station.dart';
import 'components/station_detail_shared.dart';

// ==========================================
// WIDGET DETTAGLI PER COLONNINE ELETTRICHE
// ==========================================

class EvStationDetailScreen extends StatelessWidget {
  final EvStation station; //dati della colonnina EV
  final LatLng userLocation; //localizzazione dell'utente

  //colori per l'header
  static const Color headerColor = Color(0xFF0B101E);
  static const Color accentColor = Color(0xFF00FFCC);

  //costruttore del widget
  const EvStationDetailScreen({
    super.key,
    required this.station,
    required this.userLocation,
  });

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    //calcolo della distanza della colonnina dalla posizione dell'utente
    final double distanceMeters = Geolocator.distanceBetween(
      userLocation.latitude,
      userLocation.longitude,
      station.latitudine,
      station.longitudine,
    );

    //formattazione del titolo della schermata (nome e operatore)
    String title;
    final nome = station.nome;
    final operatore = station.operatoreNome;
    if (nome != null && operatore != null) {
      title = '$nome | $operatore';
    } else {
      //(?? equivale a un if-else)
      title = nome ?? operatore ?? 'Colonnina EV';
    }

    //tutto il widget è contenuto in un DefaultTabController per gestire le tab
    return DefaultTabController(
      length: 3, //numero di tab
      child: Scaffold(
        backgroundColor: Colors.white, //colore dello sfondo
        //APP BAR (pulsante indietro, salvataggio, condivisione ect.)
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
        //CORPO PRINCIPALE (lista di connettori, recensioni ect.)
        body: Column(
          children: [
            // --- HEADER ---
            StationDetailHeader(
              title: title,
              address: station.indirizzo ?? '',
              city: station.comune ?? '',
              distanceLabel: formatDistance(distanceMeters),
              logoAsset: station.logoAsset,
              headerColor: headerColor,
              accentColor: accentColor,
            ),

            // --- TAB BAR ---
            Container(
              color: headerColor,
              child: TabBar(
                indicatorColor: accentColor,
                indicatorWeight: 3,
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: accentColor,
                unselectedLabelColor: Colors.white54,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
                tabs: const [
                  Tab(text: 'RICARICA'),
                  Tab(text: 'RECENSIONI'),
                  Tab(text: 'INFO'),
                ],
              ),
            ),

            // --- TAB VIEWS ---
            Expanded(
              child: TabBarView(
                children: [
                  _EvConnectorsList(station: station),
                  const Center(child: Text('Recensioni (TBD)')),
                  const Center(child: Text('Info (TBD)')),
                ],
              ),
            ),
          ],
        ),
        //PULSANTE "OTTIVI INDICAZIONI" (contenuto in una bottom navigation bar)
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double
                  .infinity, //larghezza massima (infinity indica la larghezza massima consentita dal padre)
              height: 50,
              child: GetDirectionsButton(
                //pulsante "Ottieni indicazioni"
                onPressed: () => openGoogleMapsDirections(
                  context,
                  station.latitudine,
                  station.longitudine,
                ),
                //colore del pulsante
                backgroundColor: accentColor,
                foregroundColor: Colors.black,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

//widget privato per la lista di connettori della colonnina
class _EvConnectorsList extends StatelessWidget {
  final EvStation station; //dati della colonnina EV

  //costruttore del widget
  const _EvConnectorsList({required this.station});

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    //se non ci sono conettori, mostro un messaggio
    if (station.connettori.isEmpty) {
      return const Center(child: Text('Nessun connettore disponibile'));
    }

    //tutto il widget è contenuto in un SingleChildScrollView per gestire lo scroll della lista
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0), //padding
      child: Column(
        crossAxisAlignment: CrossAxisAlignment
            .start, //allignemento dei figli rispetto all'asse x di Column
        children: [
          const Text(
            //titoletto
            'INFO RICARICA',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 16),
          //lista di connettori (... è un operatore dove prende ogni widget generato da .map() e lo inserisce individualmente in questa lista)
          ...station.connettori.map((c) => _buildConnectorCard(c)),
        ],
      ),
    );
  }

  //metodo Widget privato per la card di un singolo connettore
  Widget _buildConnectorCard(EvConnector connector) {
    //gestione grafica dello stato del connettore
    //TODO:da fixare in modo tale che è alineato ai tipi di stati del conettore nel DB
    final bool isOperativa =
        connector.stato?.toLowerCase() == 'operativa' ||
        connector.stato?.toLowerCase() == 'available';
    final Color statusColor = isOperativa ? Colors.green : Colors.grey;

    //icona del connettore
    //TODO:da prendere le icone e metterle nel progetto
    IconData iconData = Icons.electrical_services;
    if (connector.tipo?.toLowerCase().contains('type 2') ?? false) {
      iconData = Icons.ev_station;
    } else if (connector.tipo?.toLowerCase().contains('type 3a') ?? false) {
      iconData = Icons.bolt;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12), //margine inferiore
      padding: const EdgeInsets.all(16), //padding
      decoration: BoxDecoration(
        //stile della card
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment
            .center, //allignemento dei figli rispetto all'asse y di Row
        children: [
          Icon(
            iconData,
            color: const Color(0xFF0B101E),
            size: 30,
          ), //icona del connettore
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment
                  .start, //allignemento dei figli rispetto all'asse x di Column
              children: [
                //nome del connettore
                Text(
                  connector.tipo ?? 'Connettore Sconosciuto',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                //potenza del connettore e quantità
                Text(
                  '${connector.potenzaKw != null ? '${connector.potenzaKw} kW • ' : ''}x${connector.quantita ?? 1}',
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
              ],
            ),
          ),
          Column(
            //stato del connettore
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
