import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../models/gas_station.dart';
import '../models/gas_station_repository.dart';
import 'components/station_detail_shared.dart';

/// Metodo di utilità per associare ad ogni tipo di carburante un colore.
Color _coloreCarburante(String nome) {
  final n = nome.toLowerCase();
  if (n.contains('diesel') || n.contains('gasolio')) {
    return const Color(0xFF424242);
  }
  if (n.contains('hvo') || n.contains('rehvo')) {
    return const Color(0xFF76FF03);
  }
  if (n.contains('benzina')) {
    return const Color(0xFF2E7D32);
  }
  if (n.contains('gpl') || n.contains('lpg')) {
    return const Color(0xFF00574B);
  }
  if (n.contains('metano') || n.contains('gnc')) {
    return const Color(0xFF01579B);
  }
  if (n.contains('gnl') || n.contains('lng')) {
    return const Color(0xFF00B8D4);
  }
  return Colors.black;
}

/// Costruisce il testo da condividere per un benzinaio.
String _buildGasStationShareText(GasStation station) {
  final sb = StringBuffer();
  sb.writeln('⛽ *${station.bandiera ?? 'Stazione'}*');
  sb.writeln('📍 ${station.indirizzo ?? ''}, ${station.comune ?? ''}\n');

  if (station.prezzoBenzina != null && station.prezzoBenzina! > 0) {
    sb.writeln('🟢 Benzina: ${station.prezzoBenzina!.toStringAsFixed(3)}€');
  }
  if (station.prezzoDiesel != null && station.prezzoDiesel! > 0) {
    sb.writeln('🟠 Diesel: ${station.prezzoDiesel!.toStringAsFixed(3)}€');
  }
  if (station.prezzoGpl != null && station.prezzoGpl! > 0) {
    sb.writeln('🟣 GPL: ${station.prezzoGpl!.toStringAsFixed(3)}€');
  }
  if (station.prezzoMetano != null && station.prezzoMetano! > 0) {
    sb.writeln('🔵 Metano: ${station.prezzoMetano!.toStringAsFixed(3)}€');
  }

  sb.writeln('\nGuarda su Google Maps:');
  sb.write(
    'https://www.google.com/maps/search/?api=1&query=${station.latitudine},${station.longitudine}',
  );

  return sb.toString();
}

// ==========================================
// WIDGET DETTAGLI PER BENZINAI
// ==========================================

class GasStationDetailScreen extends StatelessWidget {
  final GasStation station; //benzinaio
  final LatLng userLocation; //posizione dell'utente

  //colori per l'header
  static const Color headerColor = Color(0xFF002821);
  static const Color accentColor = Color(0xFFE0FF1A);

  //costruttore del widget
  const GasStationDetailScreen({
    super.key,
    required this.station,
    required this.userLocation,
  });

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    //calcolo della distanza tra l'utente e la stazione
    final double distanceMeters = Geolocator.distanceBetween(
      userLocation.latitude,
      userLocation.longitude,
      station.latitudine,
      station.longitudine,
    );

    //tutto il widget è contenuto in un DefaultTabController per gestire le tab
    return DefaultTabController(
      length: 2,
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
              onPressed: () => Share.share(_buildGasStationShareText(station)),
            ),
            IconButton(
              icon: const Icon(Icons.bookmark_border, color: Colors.white),
              onPressed: () {
                /* TODO: Salvataggio */
              },
            ),
          ],
        ),
        //CORPO PRINCIPALE (lista di carburanti, recensioni ect.)
        body: Column(
          children: [
            // --- HEADER ---
            StationDetailHeader(
              //header della schermata
              title: station.bandiera ?? 'Stazione Sconosciuta',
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
                tabs: const [
                  Tab(text: 'PREZZI'),
                  Tab(text: 'INFO'),
                ],
              ),
            ),

            // --- TAB VIEWS ---
            Expanded(
              child: TabBarView(
                children: [
                  _GasPricesList(station: station, accentColor: accentColor),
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
              width: double.infinity,
              height: 50,
              child: GetDirectionsButton(
                //azione da eseguire al click sul pulsante "Ottieni indicazioni"
                onPressed: () => openGoogleMapsDirections(
                  context,
                  station.latitudine,
                  station.longitudine,
                ),
                backgroundColor: accentColor,
                foregroundColor: headerColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

//widget privato per la lista di prezzi della stazione
class _GasPricesList extends StatefulWidget {
  final GasStation station; //dati della stazione
  final Color accentColor; //colore "secondario"

  //costruttore del widget
  const _GasPricesList({required this.station, required this.accentColor});

  @override
  State<_GasPricesList> createState() => _GasPricesListState();
}

//stato del widget _GasPricesList
class _GasPricesListState extends State<_GasPricesList> {
  bool _isServito =
      false; //booleano per verificare se il servito è attivo o meno
  final GasStationRepository _repo =
      GasStationRepository(); //repository dei benzinai
  List<GasPrice>? _prezzi; //lista di prezzi
  List<MediaRegionale> _medie = []; //lista di medie regionali
  String? _errore; //stringa di errore

  static const double _sogliaInMedia =
      0.0005; //soglia minima per la comparazione della media regionale

  //funzione di inizializzazione del widget
  @override
  void initState() {
    super.initState();
    _loadPrezzi();
  }

  //funzione di caricamento dei prezzi
  Future<void> _loadPrezzi() async {
    try {
      //carico i prezzi e le medie regionali in parallelo
      final results = await Future.wait([
        _repo.fetchPrezziByImpianto(widget.station.idImpianto),
        _repo.fetchMedieRegionaliByProvincia(widget.station.provincia),
      ]);
      if (mounted) {
        //aggiorno lo stato del widget con i nuovi dati
        setState(() {
          _prezzi = results[0] as List<GasPrice>;
          _medie = results[1] as List<MediaRegionale>;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errore = 'Impossibile caricare i prezzi');
      }
    }
  }

  //funzione di fetching della media regionale
  MediaRegionale? _trovaMediaRegionale(GasPrice prezzo) {
    //ciclo per ogni media nella lista di medie regionali
    for (final media in _medie) {
      //se la media è per i self (cosi per il prezzo) e il nome del carburante della media è uguale a quello del carburante dato in input
      //ritorno la media stessa
      if (media.isSelf == prezzo.isSelf &&
          media.tipologia.trim().toLowerCase() ==
              prezzo.descCarburante.trim().toLowerCase()) {
        return media;
      }
    }
    //altrimenti ritorno null
    return null;
  }

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    //contenitore principale (SingleChildScrollView ci permette di scorrere il contenuto)
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0), //padding
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment
                .spaceBetween, //allignemento dei figli rispetto all'asse x di Row
            children: [
              const Text(
                //titoletto
                'POMPE DISPONIBILI',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  fontFamily: 'Chakra Petch',
                ),
              ),
              Row(
                children: [
                  const Text(
                    'Servito',
                    style: TextStyle(
                      color: Colors.black54,
                      fontFamily: 'Chakra Petch',
                    ),
                  ),
                  const SizedBox(width: 8),
                  //switch per abilitare/disabilitare il self-service
                  Switch(
                    value: _isServito,
                    onChanged: (val) => setState(() => _isServito = val),
                    activeThumbColor: Colors.black,
                    activeTrackColor: widget.accentColor,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildContent(), //richiamo il widget per la creazione del UI del contenuto
        ],
      ),
    );
  }

  //widget che "prepara" il contenuto della lista di prezzi
  Widget _buildContent() {
    //gestione degli errori
    if (_errore != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 32),
        child: Text(_errore!, style: const TextStyle(color: Colors.redAccent)),
      );
    }

    if (_prezzi == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    //gestione della lista di prezzi (filtraggio in base al self-service)
    final filtrati = _prezzi!.where((p) => p.isSelf == !_isServito).toList();

    //ordino i prezzi filtrati per ordine alfabetico
    filtrati.sort((a, b) => a.descCarburante.compareTo(b.descCarburante));

    //se la lista è vuota, ritorno un messaggio
    if (filtrati.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 32),
        child: Text(
          !_isServito
              ? 'Nessun prezzo self-service disponibile.'
              : 'Nessun prezzo servito disponibile.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.black54),
        ),
      );
    }
    //altrimenti ritorno la lista di prezzi filtrati
    return Column(children: filtrati.map(_buildGasCard).toList());
  }

  //widget che crea una card per ogni prezzo
  Widget _buildGasCard(GasPrice prezzo) {
    final media = _trovaMediaRegionale(prezzo); //media regionale
    Color?
    trendColor; //colore del trend (rosso se il carburante costa piu della media, verde altrimenti)
    IconData? trendIcon; //icona del trend
    String? trendLabel; //testo del trend

    //gestione del trend
    if (media != null) {
      final delta = prezzo.prezzo - media.prezzoMedio;
      if (delta > _sogliaInMedia) {
        trendColor = Colors.red;
        trendIcon = Icons.arrow_drop_up;
        trendLabel = '+${delta.toStringAsFixed(3).replaceAll('.', ',')}';
      } else if (delta < -_sogliaInMedia) {
        trendColor = Colors.green;
        trendIcon = Icons.arrow_drop_down;
        trendLabel = '-${delta.abs().toStringAsFixed(3).replaceAll('.', ',')}';
      } else {
        trendColor = Colors.grey;
        trendIcon = null;
        trendLabel = '=0,000';
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12), //margine inferiore
      padding: const EdgeInsets.all(16), //padding
      decoration: BoxDecoration(
        //stile della card
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black),
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            //icona del carburante
            'assets/icons/gas/fuel_pump.svg',
            width: 30,
            height: 30,
            colorFilter: ColorFilter.mode(
              _coloreCarburante(
                prezzo.descCarburante,
              ), //colore in base al carburante
              BlendMode.srcIn,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment
                  .start, //allignemento dei figli rispetto all'asse x di Column
              children: [
                Text(
                  //nome del carburante
                  prezzo.descCarburante,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black,
                    fontFamily: 'DMSans',
                  ),
                ),
                Text(
                  //prezzo del carburante
                  '${prezzo.prezzo.toStringAsFixed(3)} €',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Chakra Petch',
                  ),
                ),
              ],
            ),
          ),
          if (trendLabel != null)
            Column(
              //trend del carburante (se esiste)
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (trendIcon != null)
                  Icon(trendIcon, color: trendColor, size: 20),
                Text(
                  trendLabel,
                  style: TextStyle(
                    color: trendColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
