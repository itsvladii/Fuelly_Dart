import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/ev_station.dart';
import '../models/gas_station.dart';
import 'components/station_card.dart';
import 'components/bottom_navbar.dart';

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
  bool _showGas = true; //mostra i marker dei benzinai
  bool _showEv = true; //mostra i marker delle colonnine EV
  NavSection _selectedSection =
      NavSection.mappa; //sezione attualmente selezionata nella bottom nav bar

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
    //se il filtro per i benzinai è attivo, aggiungo i relativi marker
    if (_showGas) {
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
    }

    //se il filtro per le colonnine EV è attivo, aggiungo i relativi marker
    if (_showEv) {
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
    }

    setState(() {}); //aggiorno lo stato della pagina
  }

  //funzione privata utilizzato per filtrare i marker che non sono dei benzinai
  void _toggleShowGas() {
    setState(() {
      _showGas = !_showGas; //cambio lo stato del filtro per i benzinai
      // pulisco eventuale selezione tra i tipi
      if (!_showGas && _selectedGasStation != null) _selectedGasStation = null;
      _buildMarkers();
    });
  }

  //funzione privata utilizzato per filtrare i marker che non sono delle colonnine elettriche
  void _toggleShowEv() {
    setState(() {
      _showEv = !_showEv; //cambio lo stato del filtro per le colonnine EV
      // pulisco eventuale selezione tra i tipi
      if (!_showEv && _selectedEvStation != null) _selectedEvStation = null;
      _buildMarkers();
    });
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
      //TODO:da cambiare il metodo in quanto deprecato
      controller.setMapStyle(_mapStyle);
    }
  }

  //funzione asincrona privata che sposta la camera della mappa alla posizone dell'utente
  Future<void> _goToUserLocation() async {
    if (_mapController == null) return;

    await _mapController!.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: widget.userLocation, zoom: 15.0),
      ),
    );
  }

  //METODO PRINCIPALE DI COSTRUZIONE DEL WIDGET
  @override
  Widget build(BuildContext context) {
    //forzatura della status bar di Android a rimanere in light mode
    //(con lo stile custom della mappa non si leggeva nulla)
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor:
            Colors.transparent, //status bar trasparente (solo in Android)
        statusBarIconBrightness:
            Brightness.light, //icone in light mode (solo in Android)
        statusBarBrightness:
            Brightness.dark, //status bar in dark mode (solo in iOS)
      ),
    );

    //true se è selezionato un benzinaio o una colonnina EV (card visibile)
    final bool hasSelection =
        _selectedGasStation != null || _selectedEvStation != null;

    return Scaffold(
      body: Stack(
        //widget usato per "sovrapporre" piu widget uno sopra l'altro
        children: [
          GoogleMap(
            //widget della mappa di Google Maps
            onMapCreated:
                _onMapCreated, //azione dda effettuare a mappa caricata
            //(_) indica che non passiamo nulla alla funzione (funzione anonima)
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
          // pulsanti di filtro in alto a destra
          Positioned(
            top: 60,
            right: 16,
            child: Row(
              children: [
                FloatingActionButton(
                  heroTag: 'filter_gas',
                  backgroundColor: _showGas
                      ? const Color(0xFF092E23)
                      : Colors.black54,
                  onPressed: _toggleShowGas,
                  tooltip: 'Filtra benzinai',
                  child: Icon(
                    Icons.local_gas_station,
                    color: _showGas ? const Color(0xFFE0FF1A) : Colors.white70,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 12),
                FloatingActionButton(
                  heroTag: 'filter_ev',
                  backgroundColor: _showEv
                      ? const Color(0xFF0B101E)
                      : Colors.black54,
                  onPressed: _toggleShowEv,
                  tooltip: 'Filtra colonnine EV',
                  child: Icon(
                    Icons.bolt,
                    color: _showEv ? const Color(0xFF00FFCC) : Colors.white70,
                    size: 30,
                  ),
                ),
              ],
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            bottom: hasSelection
                ? 200 // con la card aperta, la nav bar è "scomparsa" quindi basta lo spazio per la card
                : 106, // a riposo, la nav bar è visibile, lascio lo spazio per non sovrapporla
            right: 16,
            child: FloatingActionButton(
              heroTag: 'goto_user',
              backgroundColor: Colors.blue,
              onPressed: _goToUserLocation,
              tooltip: 'Vai a posizione utente',
              child: const Icon(
                Icons.my_location,
                color: Color.fromARGB(255, 255, 255, 255),
              ),
            ),
          ),
          if (hasSelection)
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
          // bottom navigation bar: quando è aperta una card "scompare" sotto il
          // bordo dello schermo, quando la card si chiude torna a salire su
          AnimatedPositioned(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            left: 16,
            right: 16,
            bottom: hasSelection ? -120 : 16,
            child: BottomNavBar(
              selected: _selectedSection,
              onSectionSelected: (section) {
                setState(() => _selectedSection = section);
                //TODO: qui andrà gestita la navigazione vera e propria verso
                //le altre schermate (Salvati, Cerca, Profilo) quando saranno pronte
              },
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
      return StationCard(
        title: station.bandiera ?? 'Stazione', //il titolo della card
        subtitle:
            '${station.indirizzo ?? ''}${station.comune != null ? ', ${station.comune}' : ''}', //il "sottotitolo" della card (indirizzo e comune)
        price: station.prezzoBenzina != null
            ? 'B: ${station.prezzoBenzina!.toStringAsFixed(3)}€'
            : 'B:N/D',
        secondaryPrice: station.prezzoDiesel != null
            ? 'D: ${station.prezzoDiesel!.toStringAsFixed(3)}€'
            : 'D:N/D',
        color: const Color(0xFF092E23), //il colore dello sfondo della card
        accentColor: const Color(
          0xFFE0FF1A,
        ), //il colore "secondario" della card
        logoAsset: station.logoAsset,
      );
    }

    //se non ho selezionato un benzinaio, sarà allora una colonnina elettrica,
    //quindi creo una card con le stesse caratteristiche ma con dati differenti
    final station = _selectedEvStation!;
    return StationCard(
      title: station.nome ?? station.operatoreNome ?? 'Colonnina EV',
      subtitle:
          '${station.indirizzo ?? ''}${station.comune != null ? ', ${station.comune}' : ''}',
      price: station.numPunti != null ? '${station.numPunti} prese' : 'N/D',
      color: const Color(0xFF0B101E),
      accentColor: const Color(0xFF00FFCC),
      logoAsset: station.logoAsset,
    );
  }
}
