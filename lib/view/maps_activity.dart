import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import '../models/colonninaEV.dart';
import '../models/benzinaio.dart';
import '../models/colonninaEV_repository.dart';
import '../models/benzinaio_repository.dart';
import 'components/station_card.dart';
import 'components/bottom_navbar.dart';
import './dettagli/dettagli_benzinaio.dart';
import './dettagli/dettagli_colonninaEV.dart';
import './profilo_activity.dart';
import './salvati_activity.dart';
//import './ricerca_activity.dart';

//classe che gestisce il widget della mappa
class MapsActivity extends StatefulWidget {
  final List<Benzinaio> listaBenzinai; //lista di tutti i benzinai
  final List<ColonninaEV>
  listaColonnineEV; //lista di tutte le colonnine di ricarica per le EV
  final LatLng userLocation; //coordinate della posizione dell'utente

  //costruttore della classe
  const MapsActivity({
    super.key,
    required this.listaBenzinai,
    required this.listaColonnineEV,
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
  late BitmapDescriptor _markerGas; //png del marker per i benzinai
  late BitmapDescriptor _markerEV; //png del marker per le colonnine
  String? _mapStyle; //stile della mappa (opzionale)
  GoogleMapController? _mapController; //controller della mappa
  Benzinaio? _benzinaioSelezionato; //benzinaio selezionato
  ColonninaEV? _colonninaSelezionata; //colonnina di ricarica EV selezionata
  bool _mostraBenzinai = true; //mostra i marker dei benzinai
  bool _mostraColonnineEV = true; //mostra i marker delle colonnine EV
  SezioniNavbar _selectedSection = SezioniNavbar
      .mappa; //sezione attualmente selezionata nella bottom nav bar

  final TextEditingController _searchController =
      TextEditingController(); //controller per la barra di ricerca
  bool _isSearching = false; // Per mostrare un indicatore di caricamento
  late List<Benzinaio> _currentGasStations; // Liste locali modificabili
  late List<ColonninaEV> _currentEvStations; // Liste locali modificabili
  final BenzinaioRepository _gasRepo =
      BenzinaioRepository(); // Repository per i benzinai
  final ColonninaEVRepository _evRepo =
      ColonninaEVRepository(); // Repository per le colonnine EV

  bool _showSearchAreaButton =
      false; //booleano per mostrare il pulsante "cerca in questa area"
  LatLng? _currentCameraCenter; //coordinate della posizione della camera
  bool _isFirstLoad = true;

  //metodo di inizializzazione dello stato
  @override
  void initState() {
    super.initState();
    _center = widget
        .userLocation; //coordinate del centro della mappa sono le coordinate della posizione dell'utente
    _currentGasStations = List.from(widget.listaBenzinai);
    _currentEvStations = List.from(widget.listaColonnineEV);
    _loadMapStyle(); //richiamo la funzione di caricamento dello stile della mappa
    _loadMarkerIcons(); //richiamo la funzione di caricamento dei marker
  }

  //funzione privata che carica lo stile custom della mappa
  //Future<void> indica che la funzione è asincrona e restituisce un Future (valore disponibili in futuro) che completa senza valore
  //(TLDR essenzialmente avvisa al programma che "ha fatto tutto")
  Future<void> _loadMapStyle() async {
    //ricavo lo stile custom della mappa (lo carico sotto forma di stringa JSON)
    _mapStyle = await rootBundle.loadString('assets/map_style.json');
    //se tutto va bene, aggiorno lo stato della mappa (essenzialemente "applico" lo stile alla variabile, poi su GoogleMap viene applicata)
    if (_mapController != null && _mapStyle != null) {
      setState(() {
        /*aggiorno lo stile della mappa */
      });
    }
  }

  //funzione privata che carica i marker custom per i benzinai e le colonnine di ricarica EV
  //anche qui è una funzione asincrona che restituisce un Future che completa senza valore
  Future<void> _loadMarkerIcons() async {
    //mi ricavo il png del marker per i benzinai e le colonnine di ricarica EV
    //e li imposto in una dimensione 40x40
    _markerGas = await BitmapDescriptor.asset(
      const ImageConfiguration(size: Size(40, 40)),
      'assets/markers/ic_fuel_marker.png',
    );
    _markerEV = await BitmapDescriptor.asset(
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
    if (_mostraBenzinai) {
      for (final station in _currentGasStations) {
        _markers.add(
          Marker(
            markerId: MarkerId('gas_${station.idImpianto}'),
            position: LatLng(station.latitudine, station.longitudine),
            icon: _markerGas,
            onTap: () => _selezionaBenzinaio(station),
          ),
        );
      }
    }

    //se il filtro per le colonnine EV è attivo, aggiungo i relativi marker
    if (_mostraColonnineEV) {
      for (final station in _currentEvStations) {
        _markers.add(
          Marker(
            markerId: MarkerId('ev_${station.ocmId}'),
            position: LatLng(station.latitudine, station.longitudine),
            icon: _markerEV,
            onTap: () => _selezionaColonninaEV(station),
          ),
        );
      }
    }

    setState(() {}); //aggiorno lo stato della pagina
  }

  //funzione privata asincrona che effettua la ricerca dato un input dalla barra di ricerca
  Future<void> _ricercaLuogo(String query) async {
    if (query.isEmpty) return; //se la query è vuota, finisco qui

    //chiudo la tastiera
    FocusScope.of(context).unfocus();

    setState(() {
      _isSearching =
          true; //aggiorno lo stato del widget per mostrare l'indicatore di caricamento
    });

    try {
      List<Location> locations = await locationFromAddress(
        query,
      ); //ottengo tutti i luoghi con lo stesso nome indicato dalla query
      if (locations.isNotEmpty) {
        //se non è vuota la ricerca, prendo il primo risultato e mi ricavo le coordinate
        final loc = locations.first;
        final target = LatLng(loc.latitude, loc.longitude);

        //sposto la camera della mappa alle coordinate del luogo
        if (_mapController != null) {
          await _mapController!.animateCamera(
            CameraUpdate.newCameraPosition(
              CameraPosition(target: target, zoom: 14.0),
            ),
          );
        }

        //scarico i benzinai/colonnine vicine da Supabase nel luogo ricercato
        final newGas = await _gasRepo.fetchBenzinaiVicini(
          lat: loc.latitude,
          lon: loc.longitude,
        );
        final newEv = await _evRepo.fetchColonnineVicine(
          lat: loc.latitude,
          lon: loc.longitude,
        );

        //aggiorno lo stato e ricostruisco i marker
        setState(() {
          _currentGasStations = newGas;
          _currentEvStations = newEv;
          _rimuoviSelezioneStazione(); //chiudo eventuali card aperte
        });
        _buildMarkers(); //richiamo la funzione di costruzione dei marker
      }
    } catch (e) {
      //nel caso in cui il luogo non venga trovato, mostro un messaggio di errore
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Luogo non trovato.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
            behavior:
                SnackBarBehavior.floating, // Rende la snackbar "fluttuante"
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                30.0,
              ), // Dà la forma a pillola
            ),
            // Il margin la sposta verso l'alto.
            // bottom: 100 è calcolato in base all'altezza stimata della tua NavBar + il suo offset
            margin: const EdgeInsets.only(bottom: 120, left: 80, right: 80),
            backgroundColor: const Color.fromARGB(
              200,
              30,
              30,
              30,
            ), // Un grigio scuro elegante
            elevation: 6,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } finally {
      setState(() {
        _isSearching =
            false; //alla fine, cambio isSearching per indicare che ho smesso di cercare
      });
    }
  }

  //funzione privata asincrona per la ricerca data la posizone della camera della mappa
  Future<void> _ricercaInArea() async {
    if (_currentCameraCenter == null) {
      return;
    } //se non è settato il centro della camera, finisco qui

    setState(() {
      _isSearching = true;
      _showSearchAreaButton = false; //nascondi subito il pulsante
    });

    try {
      //latitudine e longitudine della posizione della camera
      final lat = _currentCameraCenter!.latitude;
      final lon = _currentCameraCenter!.longitude;

      //scarico i benzinai/colonnine vicine alla posizione della camera
      final newGas = await _gasRepo.fetchBenzinaiVicini(lat: lat, lon: lon);
      final newEv = await _evRepo.fetchColonnineVicine(lat: lat, lon: lon);

      //aggiorno lo stato e ricostruisco i marker
      setState(() {
        _currentGasStations = newGas;
        _currentEvStations = newEv;
        _rimuoviSelezioneStazione();
      });
      _buildMarkers();
    } catch (e) {
      // Potresti mostrare una snackbar di errore generico qui
    } finally {
      setState(() {
        _isSearching = false;
      });
    }
  }

  //funzione privata utilizzato per filtrare i marker che non sono dei benzinai
  void _toggleMostraBenzinai() {
    setState(() {
      _mostraBenzinai =
          !_mostraBenzinai; //cambio lo stato del filtro per i benzinai
      // pulisco eventuale selezione tra i tipi
      if (!_mostraBenzinai && _benzinaioSelezionato != null) {
        _benzinaioSelezionato = null;
      }
      _buildMarkers();
    });
  }

  //funzione privata utilizzato per filtrare i marker che non sono delle colonnine elettriche
  void _toggleMostraColonnine() {
    setState(() {
      _mostraColonnineEV =
          !_mostraColonnineEV; //cambio lo stato del filtro per le colonnine EV
      // pulisco eventuale selezione tra i tipi
      if (!_mostraColonnineEV && _colonninaSelezionata != null) {
        _colonninaSelezionata = null;
      }
      _buildMarkers();
    });
  }

  //funzione privata che "seleziona" un benzinaio
  void _selezionaBenzinaio(Benzinaio station) {
    //aggiorno lo stato dell'app, indicando il benzinaio selezionato
    setState(() {
      _benzinaioSelezionato = station;
      _colonninaSelezionata = null;
    });

    // Sposta la camera per centrare il marker (leggermente spostato verso l'alto per non essere coperto dalla card)
    if (_mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLng(
          LatLng(station.latitudine - 0.003, station.longitudine),
        ),
      );
    }
  }

  //funzione privata che "seleziona" una colonnina di ricarica EV
  void _selezionaColonninaEV(ColonninaEV station) {
    //aggiorno lo stato dell'app, indicando la colonnina di ricarica EV selezionata
    setState(() {
      _colonninaSelezionata = station;
      _benzinaioSelezionato = null;
    });

    // Sposta la camera per centrare il marker (leggermente spostato verso l'alto per non essere coperto dalla card)
    if (_mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLng(
          LatLng(station.latitudine - 0.003, station.longitudine),
        ),
      );
    }
  }

  //funzione privata che pulisce la selezione di un benzinaio o di una colonnina di ricarica EV
  //(usata per "togliere" la card quando clicco la mappa)
  void _rimuoviSelezioneStazione() {
    //aggiorno lo stato della mappa, indicando che non ci sono stazioni selezionate
    setState(() {
      _benzinaioSelezionato = null;
      _colonninaSelezionata = null;
    });
  }

  //funzione privata che viene chiamata quando la mappa viene creata
  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller; //salvo il controller della mappa
  }

  //funzione asincrona privata che sposta la camera della mappa alla posizone dell'utente
  Future<void> _vaiPosizioneUtente() async {
    if (_mapController == null) return;
    //se il mapController è definito, sposto la camera alla posizione dell'utente
    await _mapController!.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: widget.userLocation, zoom: 15.0),
      ),
    );
  }

  // ==========================================
  // WIDGET PUBBLICO PRINCIPALE
  // ==========================================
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
        _benzinaioSelezionato != null || _colonninaSelezionata != null;

    return Scaffold(
      body: Stack(
        //widget usato per "sovrapporre" piu widget uno sopra l'altro
        children: [
          //MAPPA
          GoogleMap(
            //widget della mappa di Google Maps
            onMapCreated: _onMapCreated, //azione da effettuare a mappa caricata
            //(_) indica che non passiamo nulla alla funzione (funzione anonima)
            onTap: (_) =>
                _rimuoviSelezioneStazione(), //azione da effetuare a mappa cliccata
            initialCameraPosition: CameraPosition(
              //posizione iniziale della "camera" della mappa
              target: _center,
              zoom: 13.0,
            ), //posizione iniziale della "camera" della mappa
            zoomControlsEnabled: false, //rimossi i pulsanti di zoom default di Maps
            rotateGesturesEnabled: false, //disabilita la rotazione della mappa
            tiltGesturesEnabled: false, //disabilita la inclinazione della mappa
            markers:
                _markers, //popolo la mappa con i marker che abbiamo ricavato
            onCameraMove: (CameraPosition position) {
              // Aggiorna le coordinate in silenzio senza ricaricare l'interfaccia
              _currentCameraCenter = position.target;
            },
            onCameraIdle: () {
              //quando la mappa è "ferma", mostra il bottone (se non è il primo caricamento)
              if (_isFirstLoad) {
                _isFirstLoad = false;
                return;
              }
              if (!_isSearching) {
                setState(() {
                  _showSearchAreaButton = true;
                });
              }
            },
            style: _mapStyle, // Applica lo stile della mappa
          ),

          //BARRA DI RICERCA
          _MapSearchBar(
            controller: _searchController,
            isSearching: _isSearching,
            onSubmitted: _ricercaLuogo,
          ),

          //FAB PER FILTRAGGIO MARKER
          _FilterButtons(
            showGas: _mostraBenzinai,
            showEv: _mostraColonnineEV,
            onToggleGas: _toggleMostraBenzinai,
            onToggleEv: _toggleMostraColonnine,
          ),

          //PULSANTE "CERCA IN QUESTA AREA"
          _SearchAreaButton(
            showButton: _showSearchAreaButton,
            hasSelection: hasSelection,
            onPressed: _ricercaInArea,
          ),

          //FAB PER RIPOSIZIONE MAPPA ALLA POSIZIONE DELL'UTENTE
          _PulsanteVaiPosizioneUtente(
            hasSelection: hasSelection,
            onPressed: _vaiPosizioneUtente,
          ),

          //CARD DETTAGLI DEL MARKER SELEZIONATO
          if (hasSelection)
            //se ho selezionato un marker, creo un widget Allign con un children che è la card
            Align(
              alignment: Alignment.bottomCenter, //allineato in basso al centro
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  30 + MediaQuery.of(context).viewPadding.bottom, // Aumentato per evitare i pulsanti di navigazione
                ),
                child: _buildSelectedCard(), //widget della card
              ),
            ),

          //BOTTOM NAVIGATION BAR
          AnimatedPositioned(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            left: 16,
            right: 16,
            bottom: hasSelection
                ? -120
                : (16 + MediaQuery.of(context).viewPadding.bottom),
            child: BottomNavBar(
              selected: _selectedSection,
              onSectionSelected: (section) async {
                if (section == SezioniNavbar.mappa) return; // Già sulla mappa

                // Aggiorna lo stato locale per mostrare l'elemento selezionato durante la transizione
                setState(() => _selectedSection = section);

                if (section == SezioniNavbar.profilo) {
                  await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        ProfiloActivity(userLocation: widget.userLocation),
                    ),
                  );
                }
                else if (section == SezioniNavbar.salvati) {
                  await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        SalvatiActivity(userLocation: widget.userLocation),
                    ),
                  );
                }

                // Quando si torna alla MapsActivity (tramite pop), resettiamo la selezione su mappa
                if (mounted) {
                  setState(() => _selectedSection = SezioniNavbar.mappa);
                }

                /*if (section == SezioniNavbar.cerca) {
                  await Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: (_) => CercaScreen()));
                  if (mounted) {
                    setState(() => _selectedSection = SezioniNavbar.mappa);
                  }
                }*/
              },
            ),
          ),
        ],
      ),
    );
  }

  //METODO DI "GENERAZIONE" DELLA CARD (richiama station_card.dart)
  Widget _buildSelectedCard() {
    if (_benzinaioSelezionato != null) {
      final station = _benzinaioSelezionato!;

      return GestureDetector(
        onTap: () {
          // Naviga verso la schermata di dettaglio passando il benzinaio
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DettagliBenzinaio(
                station: station,
                userLocation: widget.userLocation,
              ),
            ),
          );
        },
        child: CardStazione(
          title: station.bandiera ?? 'Stazione',
          subtitle:
              '${station.indirizzo ?? ''}${station.comune != null ? ', ${station.comune}' : ''}',
          price: station.prezzoBenzina != null
              ? 'B: ${station.prezzoBenzina!.toStringAsFixed(3)}€'
              : 'B:N/D',
          secondaryPrice: station.prezzoDiesel != null
              ? 'D: ${station.prezzoDiesel!.toStringAsFixed(3)}€'
              : 'D:N/D',
          color: const Color(0xFF092E23),
          accentColor: const Color(0xFFE0FF1A),
          logoAsset: station.logoAsset,
        ),
      );
    }

    final station = _colonninaSelezionata!;
    return GestureDetector(
      onTap: () {
        // Naviga verso la schermata di dettaglio passando la colonnina EV
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DettagliColonninaEV(
              station: station,
              userLocation: widget.userLocation,
            ),
          ),
        );
      },
      child: CardStazione(
        title: station.nome ?? station.operatoreNome ?? 'Colonnina EV',
        subtitle:
            '${station.indirizzo ?? ''}${station.comune != null ? ', ${station.comune}' : ''}',
        price: station.numPunti != null ? '${station.numPunti} prese' : 'N/D',
        color: const Color(0xFF0B101E),
        accentColor: const Color(0xFF00FFCC),
        logoAsset: station.logoAsset,
      ),
    );
  }
}

// ==========================================
// WIDGET PRIVATI CHE COMPONGONO L'UI
// ==========================================

//Widget privato per la barra di ricerca
class _MapSearchBar extends StatelessWidget {
  final TextEditingController controller; //controller per il testo
  final bool isSearching; //stato del caricamento
  final ValueChanged<String> onSubmitted; //funzione chiamata alla ricerca

  //costruttore della classe
  const _MapSearchBar({
    required this.controller,
    required this.isSearching,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 50, // Sotto la status bar
      left: 16,
      right: 16,
      child: Container(
        decoration: BoxDecoration(
          color: const Color.fromARGB(168, 0, 0, 0),
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Cerca una città, indirizzo...',
            hintStyle: const TextStyle(color: Colors.white),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 15,
            ),
            suffixIcon: isSearching
                ? const Padding(
                    padding: EdgeInsets.all(12.0),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFE0FF1A),
                    ),
                  )
                : IconButton(
                    icon: const Icon(Icons.search, color: Color(0xFFE0FF1A)),
                    onPressed: () => onSubmitted(controller.text),
                  ),
          ),
          onSubmitted:
              onSubmitted, //permette di cercare premendo "Invio" sulla tastiera
        ),
      ),
    );
  }
}

//Widget privato per i pulsanti di filtraggio dei marker (Gas / EV)
class _FilterButtons extends StatelessWidget {
  final bool showGas; //stato visibilità benzinai
  final bool showEv; //stato visibilità colonnine EV
  final VoidCallback onToggleGas; //funzione per attivare/disattivare Gas
  final VoidCallback onToggleEv; //funzione per attivare/disattivare EV

  //costruttore della classe
  const _FilterButtons({
    required this.showGas,
    required this.showEv,
    required this.onToggleGas,
    required this.onToggleEv,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 130, // posizionato sotto la barra di ricerca
      right: 16,
      child: Row(
        children: [
          FloatingActionButton(
            //pulsante di filtraggio benzinai
            heroTag: 'filter_gas',
            backgroundColor: showGas ? const Color(0xFF092E23) : Colors.black54,
            onPressed: onToggleGas,
            tooltip: 'Filtra benzinai',
            child: Icon(
              Icons.local_gas_station,
              color: showGas ? const Color(0xFFE0FF1A) : Colors.white70,
              size: 30,
            ),
          ),
          const SizedBox(width: 12),
          FloatingActionButton(
            //pulsante di filtraggio colonnine EV
            heroTag: 'filter_ev',
            backgroundColor: showEv ? const Color(0xFF0B101E) : Colors.black54,
            onPressed: onToggleEv,
            tooltip: 'Filtra colonnine EV',
            child: Icon(
              Icons.bolt,
              color: showEv ? const Color(0xFF00FFCC) : Colors.white70,
              size: 30,
            ),
          ),
        ],
      ),
    );
  }
}

//Widget privato per il pulsante "Cerca in questa area"
class _SearchAreaButton extends StatelessWidget {
  final bool
  showButton; //Booleano per definire se il bottone deve essere visibile
  final bool
  hasSelection; //Controlla se c'è una card attiva (per spostare il bottone più in alto)
  final VoidCallback onPressed; //L'azione da lanciare al click

  //costruttore della classe
  const _SearchAreaButton({
    required this.showButton,
    required this.hasSelection,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedPositioned(
      //pulsante "cerca in questa area"
      duration: const Duration(
        milliseconds: 250,
      ), //durata animazione di fade-in
      curve: Curves.easeInOut, //tipo di interpolazione dell'animazione
      bottom: showButton && !hasSelection
          ? (110 + MediaQuery.of(context).viewPadding.bottom)
          : -60,
      // Nascondi il pulsante se una card è visibile
      left: 0,
      right: 0,
      child: Center(
        child: ElevatedButton.icon(
          //pulsante con icona
          onPressed: onPressed, //azione da eseguire al click
          style: ElevatedButton.styleFrom(
            //stile del pulsante
            backgroundColor: const Color(0xFFE0FF1A),
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
            padding: const EdgeInsets.symmetric(
              //padding del pulsante
              horizontal: 20,
              vertical: 12,
            ),
            elevation: 4, //elevazione del pulsante
          ),
          icon: const Icon(Icons.my_location, size: 20), //icona
          label: const Text(
            'Cerca in questa area', //testo
            style: TextStyle(fontWeight: FontWeight.w600), //stile testo
          ),
        ),
      ),
    );
  }
}

//Widget privato per il pulsante "Vai alla posizione utente"
class _PulsanteVaiPosizioneUtente extends StatelessWidget {
  final bool hasSelection; // Controlla se c'è una card attiva
  final VoidCallback onPressed; // L'azione da lanciare al click

  const _PulsanteVaiPosizioneUtente({
    required this.hasSelection,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      bottom: hasSelection
          ? -80
          : (106 +
                MediaQuery.of(
                  context,
                ).viewPadding.bottom), // Nascondi se una card è selezionata
      right: 16,
      child: FloatingActionButton(
        heroTag: 'goto_user',
        backgroundColor: Colors.blue,
        onPressed: onPressed,
        tooltip: 'Vai a posizione utente',
        child: const Icon(
          Icons.my_location,
          color: Color.fromARGB(255, 255, 255, 255),
        ),
      ),
    );
  }
}
