import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:vector_graphics/vector_graphics.dart';
import '../../models/colonninaEV.dart';
import '../components/dettagli_stazioni.dart';
import 'package:share_plus/share_plus.dart';

// ==========================================
// WIDGET DETTAGLI PER COLONNINE ELETTRICHE
// ==========================================

class _StatoConnettoreEV {
  final String text;
  final Color color;

  //costruttore del widget
  const _StatoConnettoreEV(this.text, this.color);
}

//metodo per la gestione UI dello stato del connettore EV
_StatoConnettoreEV _getStatusInfo(String? rawStatus) {
  final status = rawStatus?.toLowerCase().trim() ?? 'unknown';

  // STATO OPERATIVO
  if (status == 'operational' || status == 'available') {
    return const _StatoConnettoreEV('OPERATIVA', Color(0xFF2E7D32));
  }

  // STATI DI ATTESA O PARZIALI
  if (status.contains('planned')) {
    return const _StatoConnettoreEV('IN ARRIVO', Color(0xFFFBC02D));
  }
  if (status.contains('partly') || status.contains('unknown')) {
    return const _StatoConnettoreEV('STATO IGNOTO', Color(0xFFFBC02D));
  }

  // TEMPORANEAMENTE NON DISPONIBILE
  if (status.contains('temporarily')) {
    return const _StatoConnettoreEV('TEMP. NON DISPONIBILE', Color(0xFFF57C00));
  }

  // NON OPERATIVO O RIMOSSO (default)
  return const _StatoConnettoreEV('NON OPERATIVA', Colors.red);
}

/// Costruisce il testo da condividere per una colonnina di ricarica.
String buildEvStationShareText(ColonninaEV station) {
  final sb = StringBuffer();
  final stationName = station.nome ?? station.operatoreNome ?? 'Colonnina EV';
  sb.writeln('⚡ *$stationName*');
  sb.writeln('📍 ${station.indirizzo ?? ''}, ${station.comune ?? ''}\n');

  if (station.numPunti != null && station.numPunti! > 0) {
    sb.writeln('🔌 ${station.numPunti} prese disponibili');
  }
  if (station.maxPotenzaKw != null) {
    sb.writeln(
      '⚡ Potenza massima: ${station.maxPotenzaKw!.toStringAsFixed(1)} kW',
    );
  }
  if (station.stato != null) {
    sb.writeln('ℹ️ Stato: ${station.stato}');
  }

  sb.writeln('\nGuarda su Google Maps:');
  sb.write(
    'https://www.google.com/maps/search/?api=1&query=${station.latitudine},${station.longitudine}',
  );

  return sb.toString();
}

class DettagliColonninaEV extends StatelessWidget {
  final ColonninaEV station; //dati della colonnina EV
  final LatLng userLocation; //localizzazione dell'utente

  //colori per l'header
  static const Color headerColor = Color(0xFF0B101E);
  static const Color accentColor = Color(0xFF00FFCC);

  //costruttore del widget
  const DettagliColonninaEV({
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

    title = nome ?? operatore ?? 'Colonnina EV';

    //tutto il widget è contenuto in un DefaultTabController per gestire le tab
    return DefaultTabController(
      length: 1, //numero di tab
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
                //TODO:cambiare il metodo deprecato
                Share.share(buildEvStationShareText(station));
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
            HeaderDettagliStazione(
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
                  fontFamily: 'Chakra Petch',
                  fontStyle: FontStyle.italic,
                ),
                tabs: const [Tab(text: 'RICARICA')],
              ),
            ),

            // --- TAB VIEWS ---
            Expanded(
              child: TabBarView(
                children: [_ListaConnettoriEV(station: station)],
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
              child: BottoneOttieniIndicazioni(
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
class _ListaConnettoriEV extends StatelessWidget {
  final ColonninaEV station; //dati della colonnina EV

  //costruttore del widget
  const _ListaConnettoriEV({required this.station});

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
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              fontFamily: 'Chakra Petch',
            ),
          ),
          const SizedBox(height: 16),
          //lista di connettori (... è un operatore dove prende ogni widget generato da .map() e lo inserisce individualmente in questa lista)
          ...station.connettori.map((c) => _buildConnectorCard(c)),
        ],
      ),
    );
  }

  //metodo Widget privato per la card di un singolo connettore
  Widget _buildConnectorCard(ConnettoreEV connector) {
    final statusInfo = _getStatusInfo(connector.stato);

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
          VectorGraphic(
            loader: AssetBytesLoader(
              connector.iconAsset.replaceAll('.svg', '.vec'),
            ),
            width: 30,
            height: 30,
            colorFilter: const ColorFilter.mode(
              Color(0xFF0B101E),
              BlendMode.srcIn,
            ),
          ),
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
                    color: Colors.black,
                    fontFamily: 'Chakra Petch',
                  ),
                ),
                const SizedBox(height: 4),
                //potenza del connettore e quantità
                Text(
                  '${connector.potenzaKw != null ? '${connector.potenzaKw} kW • ' : ''}x${connector.quantita ?? 1}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.black54,
                    fontFamily: 'DMSans',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              //stato del connettore
              children: [
                Icon(Icons.circle, color: statusInfo.color, size: 10),
                const SizedBox(height: 4),
                Text(
                  statusInfo.text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: statusInfo.color,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                    fontFamily: 'Chakra Petch',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
