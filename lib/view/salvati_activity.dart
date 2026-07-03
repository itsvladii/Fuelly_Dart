import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/services.dart';
import '../models/benzinaio.dart';
import '../models/benzinaio_repository.dart';
import '../models/colonninaEV.dart';
import '../models/colonninaEV_repository.dart';
import 'components/bottom_navbar.dart';
import 'components/station_card.dart';
import 'dettagli/dettagli_benzinaio.dart';
import 'dettagli/dettagli_colonninaEV.dart';
import 'profilo_activity.dart';

//enum che rappresenta il tipo di stazioni mostrate nella schermata Salvati
enum _SezioniSalvati { benzinai, ev }

//schermata "Salvati": mostra i benzinai/colonnine salvati dall'utente,
//con un toggle per passare dall'uno all'altro (equivalente di SalvatiFragment.kt)
class SalvatiActivity extends StatefulWidget {
  final LatLng userLocation; //necessaria per aprire le schermate di dettaglio

  const SalvatiActivity({super.key, required this.userLocation});

  @override
  State<SalvatiActivity> createState() => _SalvatiActivityState();
}

class _SalvatiActivityState extends State<SalvatiActivity> {
  final BenzinaioRepository _gasRepo = BenzinaioRepository();
  final ColonninaEVRepository _evRepo = ColonninaEVRepository();

  _SezioniSalvati _tabSelezionato =
      _SezioniSalvati.benzinai; //tab attualmente selezionata
  bool _isLoading = true; //booleano per lo stato di caricamento

  List<Benzinaio> _benzinaiSalvati = [];
  List<ColonninaEV> _colonnineSalvate = [];

  //funzione di inizializzazione del widget
  @override
  void initState() {
    super.initState();
    _caricaSalvati();
  }

  //funzione di caricamento dei benzinai/colonnine salvati dall'utente corrente
  Future<void> _caricaSalvati() async {
    final user = Supabase.instance.client.auth.currentUser;
    //se l'utente non è loggato non c'è nulla da caricare
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final results = await Future.wait([
        _gasRepo.fetchBenzinaiSalvati(user.id),
        _evRepo.fetchColonnineSalvate(user.id),
      ]);

      if (!mounted) return;
      setState(() {
        _benzinaiSalvati = results[0] as List<Benzinaio>;
        _colonnineSalvate = results[1] as List<ColonninaEV>;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Color(
          0xFF002821,
        ), //status bar trasparente (solo in Android)
        statusBarIconBrightness:
            Brightness.light, //icone in light mode (solo in Android)
        statusBarBrightness:
            Brightness.dark, //status bar in dark mode (solo in iOS)
      ),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                //HEADER VERDE CON TITOLO E TOGGLE
                _HeaderSalvati(
                  selectedTab: _tabSelezionato,
                  onTabSelected: (tab) => setState(() => _tabSelezionato = tab),
                ),

                //CONTENUTO (lista o stato vuoto/non loggato)
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : RefreshIndicator(
                          onRefresh: _caricaSalvati,
                          child: _tabSelezionato == _SezioniSalvati.benzinai
                              ? _buildListaBenzinaiSalvati()
                              : _buildColonnineSalvate(),
                        ),
                ),
              ],
            ),
          ),

          // SFUMATURA BIANCA IN BASSO PER STACCARE LA NAVBAR DALLA LISTA
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 120 + MediaQuery.of(context).viewPadding.bottom,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withOpacity(0.0),
                      Colors.white.withOpacity(0.8),
                      Colors.white,
                    ],
                  ),
                ),
              ),
            ),
          ),

          //BOTTOM NAVIGATION BAR
          AnimatedPositioned(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            left: 16,
            right: 16,
            bottom: 16 + MediaQuery.of(context).viewPadding.bottom,
            child: BottomNavBar(
              selected: SezioniNavbar.salvati,
              onSectionSelected: (section) async {
                if (section == SezioniNavbar.mappa) {
                  Navigator.of(context).popUntil(
                    (route) => route.isFirst,
                  ); // Torna indietro alla MapsActivity
                } else if (section == SezioniNavbar.profilo) {
                  // Usa pushReplacement se vuoi che Profilo sostituisca Salvati nella cronologia
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ProfiloActivity(userLocation: widget.userLocation),
                    ),
                  );
                }
                // TODO: qui andrà gestita la navigazione verso Cerca quando sarà pronta
              },
            ),
          ),
        ],
      ),
    );
  }

  //lista dei benzinai salvati
  Widget _buildListaBenzinaiSalvati() {
    if (_benzinaiSalvati.isEmpty) {
      return _buildListaVuota('Nessun benzinaio salvato');
    }
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        100 + MediaQuery.of(context).viewPadding.bottom,
      ),
      itemCount: _benzinaiSalvati.length,
      itemBuilder: (context, index) {
        final s = _benzinaiSalvati[index];

        //prima riga: COMUNE (PROV), seconda riga: indirizzo CAP
        //es. "CASTELBELLINO (AN)\nVIA CLEMENTINA 21 60030"
        final comuneLine = [
          s.comune,
          if (s.provincia != null) '(${s.provincia})',
        ].where((e) => e != null && e.isNotEmpty).join(' ');
        final subtitle = [
          comuneLine,
          s.indirizzo,
        ].where((e) => e != null && e.isNotEmpty).join('\n');

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => DettagliBenzinaio(
                  station: s,
                  userLocation: widget.userLocation,
                ),
              ),
            ),
            child: CardStazione(
              title: s.bandiera ?? 'Stazione',
              subtitle: subtitle,
              prezzoBenzina: s.prezzoBenzina != null
                  ? 'B: ${s.prezzoBenzina!.toStringAsFixed(3)}€'
                  : 'B: N.D.',
              prezzoDiesel: s.prezzoDiesel != null
                  ? 'D: ${s.prezzoDiesel!.toStringAsFixed(3)}€'
                  : 'D: N.D.',
              color: const Color(0xFF092E23),
              accentColor: const Color(0xFFE0FF1A),
              logoAsset: s.logoAsset,
            ),
          ),
        );
      },
    );
  }

  //lista delle colonnine EV salvate
  Widget _buildColonnineSalvate() {
    if (_colonnineSalvate.isEmpty) {
      return _buildListaVuota('Nessuna colonnina salvata');
    }
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        100 + MediaQuery.of(context).viewPadding.bottom,
      ),
      itemCount: _colonnineSalvate.length,
      itemBuilder: (context, index) {
        final s = _colonnineSalvate[index];

        //prima riga: indirizzo, seconda riga: "Stazione di ricarica elettrica"
        final subtitle = [
          s.indirizzo,
          'Stazione di ricarica elettrica',
        ].where((e) => e != null && e.isNotEmpty).join('\n');

        //potenza massima tra i connettori + numero di prese
        final kw = s.maxPotenzaKw;
        final kwStr = kw != null ? '${kw.toStringAsFixed(1)} kW' : '';
        final preseStr = s.numPunti != null ? '${s.numPunti} prese' : '';
        final priceStr = [
          kwStr,
          preseStr,
        ].where((e) => e.isNotEmpty).join('   ');

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => DettagliColonninaEV(
                  station: s,
                  userLocation: widget.userLocation,
                ),
              ),
            ),
            child: CardStazione(
              title: s.nome ?? s.operatoreNome ?? 'Colonnina EV',
              subtitle: subtitle,
              prezzoBenzina: priceStr.isNotEmpty ? priceStr : 'N/D',
              color: const Color(0xFF0B101E),
              accentColor: const Color(0xFF00FFCC),
              logoAsset: s.logoAsset,
            ),
          ),
        );
      },
    );
  }

  //vista mostrata quando la lista (benzinai o colonnine) è vuota
  Widget _buildListaVuota(String message) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28.0),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.black45,
                  fontFamily: 'DMSans',
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

//widget privato per l'header verde con titolo, sottotitolo e toggle BENZINAI/EV
class _HeaderSalvati extends StatelessWidget {
  final _SezioniSalvati selectedTab;
  final ValueChanged<_SezioniSalvati> onTabSelected;

  const _HeaderSalvati({
    required this.selectedTab,
    required this.onTabSelected,
  });

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
      decoration: const BoxDecoration(
        color: Color(0xFF002821),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          //TITOLO
          const Text(
            'Salvati',
            style: TextStyle(
              color: Color(0xFFE0FF1A),
              fontSize: 32,
              fontWeight: FontWeight.bold,
              fontFamily: 'Chakra Petch',
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 4),
          //SOTTOTITOLO
          const Text(
            'Le tue stazioni preferite',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontFamily: 'DMSans',
            ),
          ),
          const SizedBox(height: 20),

          //TOGGLE BENZINAI / EV
          Row(
            children: [
              Expanded(
                child: _ToggleChip(
                  label: 'BENZINAI',
                  icon: Icons.local_gas_station,
                  selected: selectedTab == _SezioniSalvati.benzinai,
                  selectedColor: const Color(0xFFE0FF1A),
                  onTap: () => onTabSelected(_SezioniSalvati.benzinai),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ToggleChip(
                  label: 'EV',
                  icon: Icons.bolt,
                  selected: selectedTab == _SezioniSalvati.ev,
                  selectedColor: const Color(0xFF00FFCC),
                  onTap: () => onTabSelected(_SezioniSalvati.ev),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

//widget privato per il singolo pulsante del toggle BENZINAI/EV
class _ToggleChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _ToggleChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: selected ? selectedColor : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: selectedColor, width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: Colors.black87),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontFamily: 'Chakra Petch',
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
