import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'components/bottom_navbar.dart';
import 'profilo_activity.dart';
import 'salvati_activity.dart';
import 'cerca_activity.dart';
import 'maps_activity.dart';
import '../models/benzinaio.dart';
import '../models/colonninaEV.dart';
// Importa i tuoi modelli e le tue schermate...

class MainScreen extends StatefulWidget {
  final LatLng userLocation;
  final List<Benzinaio> listaBenzinai;
  final List<ColonninaEV> listaColonnineEV;

  const MainScreen({
    super.key,
    required this.userLocation,
    required this.listaBenzinai,
    required this.listaColonnineEV,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  // Teniamo traccia della sezione attiva
  SezioniNavbar _sezioneAttuale = SezioniNavbar.mappa;

  // Variabile per gestire l'animazione a scomparsa della navbar quando sei sulla mappa
  bool _nascondiNavbar = false;

  // Mappa l'enum della tua navbar all'indice intero richiesto da IndexedStack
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Usiamo uno Stack globale per sovrapporre la navbar ai contenuti (come facevi prima)
      body: Stack(
        children: [
          // 1. I CONTENUTI (Tutti caricati, ma solo uno visibile alla volta)
          IndexedStack(
            index: _currentIndex,
            children: [
              // INDICE 0: Mappa
              MapsActivity(
                userLocation: widget.userLocation,
                listaBenzinai: widget.listaBenzinai,
                listaColonnineEV: widget.listaColonnineEV,
                // Passiamo una callback per nascondere la navbar quando si clicca un marker
                onSelectionChanged: (bool hasSelection) {
                  setState(() => _nascondiNavbar = hasSelection);
                },
              ),
              // INDICE 1: Salvati
              SalvatiActivity(userLocation: widget.userLocation),
              // INDICE 2: Cerca
              CercaScreen(userLocation: widget.userLocation),
              // INDICE 3: Profilo
              ProfiloActivity(userLocation: widget.userLocation),
            ],
          ),

          // 2. LA BOTTOM NAV BAR SINGOLA
          AnimatedPositioned(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            left: 16,
            right: 16,
            // Nasconde la navbar se _nascondiNavbar è true (es. card mappa aperta)
            bottom: _nascondiNavbar
                ? -120
                : (16 + MediaQuery.of(context).viewPadding.bottom),
            child: BottomNavBar(
              selected: _sezioneAttuale,
              onSectionSelected: (section) {
                // Aggiorna semplicemente lo stato: IndexedStack farà il resto
                setState(() {
                  _sezioneAttuale = section;
                  // Se cambiamo tab, assicuriamoci che la navbar sia visibile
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
