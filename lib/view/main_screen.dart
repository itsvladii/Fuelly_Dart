import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'components/bottom_navbar.dart';
import 'profilo_activity.dart';
import 'salvati_activity.dart';
import 'cerca_activity.dart';
import 'maps_activity.dart';
import '../models/benzinaio.dart';
import '../models/colonninaEV.dart';
import 'package:flutter/services.dart';

//SCHERMATA PRINCIPALE DELL'APP, CHE INGLOBA IL RESTO DELLE "ACTIVITY" (Mappa, Cerca, Salvati, Profilo) E LA BOTTOM NAVBAR
class MainScreen extends StatefulWidget {
  final LatLng
  userLocation; // posizione dell'utente passata dalla schermata di caricamento (condivisa con tutte le altre schermate)
  final List<Benzinaio>
  listaBenzinai; // lista dei benzinai passata dalla schermata di caricamento (condivisa con tutte le altre schermate)
  final List<ColonninaEV>
  listaColonnineEV; // lista delle colonnine EV passata dalla schermata di caricamento (condivisa con tutte le altre schermate)

  //costruttore della classe
  const MainScreen({
    super.key,
    required this.userLocation,
    required this.listaBenzinai,
    required this.listaColonnineEV,
  });

  //crea lo stato della schermata principale
  @override
  State<MainScreen> createState() => _MainScreenState();
}

//stato della schermata principale
class _MainScreenState extends State<MainScreen> {
  //teniamo traccia della sezione attiva
  SezioniNavbar _sezioneAttuale =
      SezioniNavbar.mappa; //di default la sezione attiva è la mappa

  //variabile per gestire l'animazione a scomparsa della navbar quando sei sulla mappa
  bool _nascondiNavbar = false;

  //funzione di associazione tra la sezione attiva e l'indice dell'IndexedStack
  int get _currentIndex {
    switch (_sezioneAttuale) {
      case SezioniNavbar.mappa:
        return 0;
      case SezioniNavbar.salvati:
        return 1;
      case SezioniNavbar.cerca:
        return 2;
      case SezioniNavbar.profilo:
        return 3;
    }
  }

  // ==========================================
  // WIDGET PUBBLICO PRINCIPALE
  // ==========================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      //impedisce il ridimensionamento della schermata con la tastiera
      resizeToAvoidBottomInset: false,
      //usiamo uno Stack globale per sovrapporre la navbar ai contenuti
      body: Stack(
        children: [
          //l'indexed stack ci permette di mantenere in memoria le schermate non attive,
          //così da non doverle ricostruire ogni volta che si cambia tab
          //(a differenza dello stack normale dove tutti i widget sono attivi, mentre con indexed stack solo il widget "attivo" è visibile, ma le altre sono comunque in memoria)
          IndexedStack(
            index:
                _currentIndex, //indice della schermata attiva (definito dalla funzione _currentIndex)
            children: [
              // 0: MAPPA
              //AnnotatedRegion è un widget che permette di inserire un valore specifico all'interno dell'albero di rendering dell'app
              //(in questo caso lo usiamo per cambiare lo stile della barra UI di Android)
              AnnotatedRegion<SystemUiOverlayStyle>(
                value: const SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: Brightness.light,
                  statusBarBrightness: Brightness.dark,
                ),
                child: MapsActivity(
                  userLocation: widget.userLocation,
                  listaBenzinai: widget.listaBenzinai,
                  listaColonnineEV: widget.listaColonnineEV,
                  //passo una callback alla mappa per sapere quando l'utente ha selezionato una card (per nascondere la navbar)
                  onSelectionChanged: (bool hasSelection) {
                    setState(() => _nascondiNavbar = hasSelection);
                  },
                ),
              ),
              // 1: SALVATI
              AnnotatedRegion<SystemUiOverlayStyle>(
                value: const SystemUiOverlayStyle(
                  statusBarColor: Color(0xFF002821),
                  statusBarIconBrightness: Brightness.light,
                  statusBarBrightness: Brightness.dark,
                ),
                child: SalvatiActivity(userLocation: widget.userLocation),
              ),
              // 2: CERCA
              AnnotatedRegion<SystemUiOverlayStyle>(
                value: const SystemUiOverlayStyle(
                  statusBarColor: Color(0xFF002821),
                  statusBarIconBrightness: Brightness.light,
                  statusBarBrightness: Brightness.dark,
                ),
                child: CercaActivity(userLocation: widget.userLocation),
              ),
              // 3: PROFILO
              AnnotatedRegion<SystemUiOverlayStyle>(
                value: const SystemUiOverlayStyle(
                  statusBarColor: Color(0xFF002821),
                  statusBarIconBrightness: Brightness.light,
                  statusBarBrightness: Brightness.dark,
                ),
                child: ProfiloActivity(userLocation: widget.userLocation),
              ),
            ],
          ),

          //BOTTOM NAVBAR
          AnimatedPositioned(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            left: 16,
            right: 16,
            // nasconde la navbar se _nascondiNavbar è true (es. card della mappa aperta)
            bottom: _nascondiNavbar
                ? -120
                : (16 + MediaQuery.of(context).viewPadding.bottom),
            child: BottomNavBar(
              selected: _sezioneAttuale,
              onSectionSelected: (section) {
                //aggiorna semplicemente lo stato (sezione attiva)
                setState(() {
                  _sezioneAttuale = section;
                  //se cambiamo tab, assicuriamoci che la navbar sia visibile
                  _nascondiNavbar = false;
                });
              },
            ),
          ),
        ],
      ),
    );
  }
}
