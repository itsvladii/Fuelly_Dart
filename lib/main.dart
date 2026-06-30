import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'database/supabase_config.dart';
import 'models/benzinaio_repository.dart';
import 'models/colonninaEV_repository.dart';
import 'models/benzinaio.dart';
import 'models/colonninaEV.dart';
import 'view/maps_activity.dart';

//funzione di ingresso dell'applicazione (main)
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  //inizializza Supabase tramite la classe esterna su database.dart
  await SupabaseConfig.initialize();

  //avvia l'applicazione
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: MyApp()));
}

//classe della "activity" principale dell'app
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState(); //imposta lo stato della classe
}

//stato della "activity" principale, che gestisce la logica di caricamento dei dati e navigazione
class _MyAppState extends State<MyApp> {
  List<Benzinaio> _gasStations = []; //lista dei benzinai
  List<ColonninaEV> _evStations = []; //lista delle colonnine di ricarica
  String?
  _errorMessage; //stringa per eventuali messaggi di errore durante il caricamento dei dati
  LatLng _userLocation = const LatLng(
    43.5942000,
    13.5033700,
  ); // fallback in caso di errore di localizzazione (coordinate di Ancona)

  //metodo di inizializzazione dello stato, che viene chiamato quando la schermata viene creata
  @override
  void initState() {
    super.initState();
    _fetchStationsData(); //richiama il metodo per caricare i dati dei benzinai e colonnine di ricarica
  }

  //metodo privato asincrono per caricare i dati dei benzinai e delle colonnine di ricarica
  Future<void> _fetchStationsData() async {
    try {
      //ottieni la posizione dell'utente, tramite il metodo _determinePosition
      final position = await _determinePosition();

      //impostazione dei repository dei benzinai e colonnine di ricarica
      final gasRepo = BenzinaioRepository();
      final evRepo = ColonninaEVRepository();

      //dai repository, richiamo i loro metodi di fetching al DB per ottenere i benzinai/colonnine vicine alla posizione dell'utente
      final results = await Future.wait([
        gasRepo.fetchBenzinaiVicini(
          lat: position.latitude,
          lon: position.longitude,
        ),
        evRepo.fetchColonnineVicine(
          lat: position.latitude,
          lon: position.longitude,
        ),
      ]);

      //assegno i risultati ottenuti alle variabili di stato
      _gasStations = results[0] as List<Benzinaio>;
      _evStations = results[1] as List<ColonninaEV>;
      _userLocation = LatLng(position.latitude, position.longitude);

      //se il widget è ancora attivo, passiamo alla schermata definita su maps_activity.dart
      if (mounted) {
        Navigator.pushReplacement(
          context,
          //passaggio a MapsActivity con i dati dei benzinai e colonnine di ricarica e la posizione dell'utente
          MaterialPageRoute(
            builder: (context) => MapsActivity(
              gasStations: _gasStations,
              evStations: _evStations,
              userLocation: _userLocation,
            ),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Errore: $e';
      });
      //anche in caso di errore, passa alla schermata definita su maps_activity.dart
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => MapsActivity(
              gasStations: _gasStations,
              evStations: _evStations,
              userLocation: _userLocation,
            ),
          ),
        );
      }
    }
  }

  //metodo per ottenere la posizione dell'utente, con gestione dei permessi e degli errori
  Future<Position> _determinePosition() async {
    //verifico se il servizio di localizzazione è abilitato, altrimenti lancio un'eccezione
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('GPS disabilitato. Attivalo dalle impostazioni.');
    }

    //verifico i permessi di localizzazione, se negati li richiedo, altrimenti lancio un'eccezione
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Permesso posizione negato.');
      }
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception('Permesso posizione negato permanentemente.');
    }

    //se tutto è ok, ottengo e restituisco la posizione dell'utente tramite Geolocator
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy
            .high, //precisione per la posizione, in questo caso alta
      ),
    );
  }

  //metodo principale per la costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      //definisco il corpo della schermata, con al suo interno un widget "Center" che centra il suo contenuto
      body: Center(
        //dentro il body, definisco un widget "Text" che mostra il testo "FUELLY" con uno stile personalizzato
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'FUELLY', //testo da visualizzare
              //stile del testo, con colore, dimensione, peso, font e stile
              style: TextStyle(
                color: Color.fromRGBO(223, 255, 0, 1),
                fontSize: 75,
                fontWeight: FontWeight.bold,
                fontFamily: 'Chakra Petch',
                fontStyle: FontStyle.italic,
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 20),
              Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red, fontSize: 14),
              ),
            ],
            const SizedBox(height: 30),
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation(
                Color.fromRGBO(223, 255, 0, 1),
              ),
            ),
          ],
        ),
      ),
      backgroundColor: const Color.fromRGBO(
        11,
        61,
        46,
        1,
      ), //colore di sfondo della schermata
    );
  }
}
