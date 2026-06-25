import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/ev_station.dart';
import '../models/gas_station.dart';

//classe che gestisce il widget della mappa
class MapsActivity extends StatefulWidget {
  final List<GasStation> gasStations; //lista di tutti i benzinai
  final List<EvStation>
  evStations; //lista di tutte le colonnine di ricarica per le EV
  final LatLng userLocation; //coordinate della posizione dell'utente

  //costruttore della classe
  const MapsActivity({
    super.key,
    required this.gasStations,
    required this.evStations,
    required this.userLocation,
  });

  //stato della classe
  @override
  State<MapsActivity> createState() => _MapsActivityState();
}

//stato della classe
class _MapsActivityState extends State<MapsActivity> {
  final Set<Marker> _markers =
      {}; //set di marker (un set non contiene duplicati)
  late final LatLng _center; //coordinate del centro della mappa
  late BitmapDescriptor _fuelIcon; //png del marker per i benzinai
  late BitmapDescriptor _evIcon; //png del marker per le colonnine
  String? _mapStyle; //stile della mappa (opzionale)
  GoogleMapController? _mapController; //controller della mappa
  GasStation? _selectedGasStation; //benzinaio selezionato
  EvStation? _selectedEvStation; //colonnina di ricarica EV selezionata

  //funzione di inizializzazione dello stato
  @override
  void initState() {
    super.initState();
    _center = widget
        .userLocation; //coordinate del centro della mappa sono le coordinate della posizione dell'utente
    _loadMapStyle(); //richiamo la funzione di caricamento dello stile della mappa
    _loadMarkerIcons(); //richiamo la funzione di caricamento dei marker
  }

  //funzione privata che carica lo stile custom della mappa
  //Future<void> indica che la funzione è asincrona e restituisce un Future (valore disponibili in futuro) che completa senza valore
  //(TLDR essenzialmente avvisa al programma che "ha fatto tutto")
  Future<void> _loadMapStyle() async {
    //ricavo lo stile custom della mappa (lo carico sotto forma di stringa JSON)
    _mapStyle = await rootBundle.loadString('assets/map_style.json');
    //se tutto va bene, applico lo stile alla mappa
    if (_mapController != null && _mapStyle != null) {
      //TODO: da rivedere il metodo di applicazione dello stile della mappa
      _mapController!.setMapStyle(_mapStyle);
    }
    //una volta fatto tutto, indico all'interfaccia di aggiornarsi
    setState(() {
      /*aggiorno lo stile della mappa */
    });
  }

  //funzione privata che carica i marker custom per i benzinai e le colonnine di ricarica EV
  //anche qui è una funzione asincrona che restituisce un Future che completa senza valore
  Future<void> _loadMarkerIcons() async {
    //mi ricavo il png del marker per i benzinai e le colonnine di ricarica EV
    //e li imposto in una dimensione 40x40
    _fuelIcon = await BitmapDescriptor.asset(
      const ImageConfiguration(size: Size(40, 40)),
      'assets/markers/ic_fuel_marker.png',
    );
    _evIcon = await BitmapDescriptor.asset(
      const ImageConfiguration(size: Size(40, 40)),
      'assets/markers/ic_ev_marker.png',
    );
    //richiamo la funzione che costruisce i marker
    _buildMarkers();
  }

  //funzione privata che costruisce i marker per i benzinai e le colonnine di ricarica EV
  void _buildMarkers() {
    _markers.clear(); //pulisco eventuali marker gia presenti

    //ciclo per ogni benzinaio presente nella lista
    for (final station in widget.gasStations) {
      //al set di marker nella mappa aggiungo un marker con le seguenti caratteristiche:
      _markers.add(
        Marker(
          markerId: MarkerId(
            'gas_${station.idImpianto}',
          ), //id del marker (gas_idBenzinaio)
          position: LatLng(
            station.latitudine,
            station.longitudine,
          ), //coordinate del marker
          icon: _fuelIcon, //icona del marker
          onTap: () => _selectGasStation(
            station,
          ), //azione da eseguire quando il marker viene cliccato
        ),
      );
    }

    //ciclo per ogni colonnina di ricarica EV presente nella lista
    for (final station in widget.evStations) {
      //al set di marker nella mappa aggiungo un marker con le seguenti caratteristiche:
      _markers.add(
        Marker(
          markerId: MarkerId(
            'ev_${station.ocmId}',
          ), //id del marker (ev_idColonna)
          position: LatLng(
            station.latitudine,
            station.longitudine,
          ), //coordinate del marker
          icon: _evIcon, //icona del marker
          onTap: () => _selectEvStation(
            station,
          ), //azione da eseguire quando il marker viene cliccato
        ),
      );
    }

    setState(() {}); //aggiorno lo stato della pagina
  }

  //funzione privata che "seleziona" un benzinaio
  void _selectGasStation(GasStation station) {
    //aggiorno lo stato dell'app, indicando il benzinaio selezionato
    setState(() {
      _selectedGasStation = station;
      _selectedEvStation = null;
    });
  }

  //funzione privata che "seleziona" una colonnina di ricarica EV
  void _selectEvStation(EvStation station) {
    //aggiorno lo stato dell'app, indicando la colonnina di ricarica EV selezionata
    setState(() {
      _selectedEvStation = station;
      _selectedGasStation = null;
    });
  }

  //funzione privata che pulisce la selezione di un benzinaio o di una colonnina di ricarica EV
  //(usata per "togliere" la card quando clicco la mappa)
  void _clearSelection() {
    //aggiorno lo stato della mappa, indicando che non ci sono stazioni selezionate
    setState(() {
      _selectedGasStation = null;
      _selectedEvStation = null;
    });
  }

  //funzione privata che viene chiamata quando la mappa viene creata
  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller; //salvo il controller della mappa
    //se lo stile della mappa è presente, lo applico alla mappa
    if (_mapStyle != null) {
      controller.setMapStyle(_mapStyle);
    }
  }

  //METODO PRINCIPALE DI COSTRUZIONE DEL WIDGET
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        //widget usato per "sovrapporre" piu widget uno sopra l'altro
        children: [
          GoogleMap(
            //widget della mappa di Google Maps
            onMapCreated:
                _onMapCreated, //azione dda effettuare a mappa caricata
            onTap: (_) =>
                _clearSelection(), //azione da effetuare a mappa cliccata
            initialCameraPosition: CameraPosition(
              target: _center,
              zoom: 13.0,
            ), //posizione iniziale della "camera" della mappa
            zoomControlsEnabled:
                false, //rimossi i pulsanti di zoom default di Maps
            markers:
                _markers, //popolo la mappa con i marker che abbiamo ricavato
          ),
          if (_selectedGasStation != null || _selectedEvStation != null)
            //se ho selezionato un marker, creo un widget Allign con un children che è la card
            Align(
              alignment: Alignment.bottomCenter, //allineato in basso al centro
              child: Padding(
                padding: const EdgeInsets.all(
                  16.0,
                ), //padding di 16px da ogni lato
                child: _buildSelectedCard(), //widget della card
              ),
            ),
        ],
      ),
    );
  }

  //METODO DI "GENERAZIONE" DELLA CARD
  Widget _buildSelectedCard() {
    //se ho selezionato un benzinaio, creo una card con le seguenti caratteristiche:
    if (_selectedGasStation != null) {
      final station =
          _selectedGasStation!; //benzinaio selezionato (il punto esclamativo indica è sicuramente non nullo)
      //return con il widget della card, con:
      return _StationCard(
        title: station.bandiera ?? 'Stazione', //il titolo della card
        subtitle:
            '${station.indirizzo ?? ''}${station.comune != null ? ', ${station.comune}' : ''}', //il "sottotitolo" della card (indirizzo e comune)
        price: station.bestPriceLabel, //il prezzo più "economico"
        color: const Color(0xFF092E23), //il colore dello sfondo della card
        accentColor: const Color(
          0xFFE0FF1A,
        ), //il colore "secondario" della card
      );
    }

    //se non ho selezionato un benzinaio, sarà allora una colonnina elettrica,
    //quindi creo una card con le stesse caratteristiche ma con dati differenti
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

/*TODO:probabilmente andrebbe migrato in un file dart separato 
visto che viene usato in piu contesti differenti?*/

//classe che gestisce il widget della card
class _StationCard extends StatelessWidget {
  final String title; //titolo della card (bandiera della stazione)
  final String
  subtitle; //"sottotitolo" della card (info secondarie come indirizzo e comune)
  final String
  price; //prezzo (FIXME:andrebbe cambiato da prezzo singolo piu conveniente al prezzo del diesel e benzina)
  final Color color; //colore dello sfondo della card
  final Color accentColor; //colore "secondario" della card

  //costruttore della classe
  const _StationCard({
    required this.title,
    required this.subtitle,
    required this.price,
    required this.color,
    required this.accentColor,
  });

  //METODO PRINCIPALE DI COSTRUZIONE DELL'WIDGET
  @override
  Widget build(BuildContext context) {
    return Material(
      //la card è un componente che si basa su Material UI
      borderRadius: BorderRadius.circular(24), //raggio della card
      elevation: 12, //"altezza" della card rispetto al padre
      color: color, //colore dello sfondo della card
      child: Container(
        //container che contiene la card
        width: double
            .infinity, //larghezza della card (infinity indica che può occupare la larghezza massima che il padre gli permette)
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 20,
        ), //padding della card (simmetrico)
        child: Column(
          //widget Colonna (asse principale: verticale, asse secondario (cross):orrizontale)
          mainAxisSize: MainAxisSize
              .min, //spazio occupato nell'asse verticale della card (min vuol'dire che è alto quanto la somma delle altezze delle figlie di Column)
          crossAxisAlignment: CrossAxisAlignment
              .start, //dove i figli vengono posizionati rispetto all'asse orrizontale (start indica che inizia da sinistra, verso destra)
          children: [
            Text(
              //titolo della card
              title,
              style: TextStyle(
                //stile testo
                fontFamily: 'Chakra Petch', //font
                color: accentColor, //colore
                fontSize: 20, //dimensione del testo
                fontWeight: FontWeight.bold, //"peso" del font (bold o meno)
                fontStyle: FontStyle.italic, //stile del font (corsivo o meno)
              ),
            ),
            const SizedBox(
              height: 8,
            ), //spazio tra il titolo e il sottotitolo (box di altezza 8px)
            Text(
              //sottotitolo della card
              subtitle,
              style: const TextStyle(
                //stile del sottotitolo
                fontFamily: 'Chakra Petch', //font
                color: Colors.white70, //colore
                fontSize: 14, //dimensione
              ),
            ),
            const SizedBox(
              height: 16,
            ), //spazio tra il sottotitolo e il costo (box di altezza 16px)
            Text(
              //costo della stazione
              price,
              style: TextStyle(
                //stile testo
                fontFamily: 'Chakra Petch', //font
                color: accentColor, //colore
                fontSize: 16, //dimensione
                fontWeight: FontWeight.w600, //"peso" del font
              ),
            ),
          ],
        ),
      ),
    );
  }
}
