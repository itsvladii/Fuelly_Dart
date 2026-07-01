import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/services.dart';
import '../models/benzinaio.dart';
import '../models/benzinaio_repository.dart';
import '../models/colonninaEV.dart';
import '../models/colonninaEV_repository.dart';
import 'auth/login_screen.dart';
import 'components/bottom_navbar.dart';
import 'components/station_card.dart';
import 'dettagli/dettagli_benzinaio.dart';
import 'dettagli/dettagli_colonninaEV.dart';
import 'profilo_activity.dart';

//enum che rappresenta il tipo di stazioni mostrate nella schermata Salvati
enum _SavedTab { benzinai, ev }

//schermata "Salvati": mostra i benzinai/colonnine salvati dall'utente,
//con un toggle per passare dall'uno all'altro (equivalente di SalvatiFragment.kt)
class SavedScreen extends StatefulWidget {
  final LatLng userLocation; //necessaria per aprire le schermate di dettaglio

  const SavedScreen({super.key, required this.userLocation});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  final BenzinaioRepository _gasRepo = BenzinaioRepository();
  final ColonninaEVRepository _evRepo = ColonninaEVRepository();

  _SavedTab _selectedTab = _SavedTab.benzinai; //tab attualmente selezionata
  bool _isLoading = true; //booleano per lo stato di caricamento
  String? _errorMessage; //messaggio di errore (se presente)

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
      _errorMessage = null;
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
        _errorMessage = 'Errore nel caricamento dei salvati.';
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
    final user = Supabase.instance.client.auth.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                //HEADER VERDE CON TITOLO E TOGGLE
                _SavedHeader(
                  selectedTab: _selectedTab,
                  onTabSelected: (tab) => setState(() => _selectedTab = tab),
                ),

                //CONTENUTO (lista o stato vuoto/non loggato)
                Expanded(
                  child: user == null
                      ? _buildLoggedOutState()
                      : _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _errorMessage != null
                      ? Center(child: Text(_errorMessage!))
                      : RefreshIndicator(
                          onRefresh: _caricaSalvati,
                          child: _selectedTab == _SavedTab.benzinai
                              ? _buildGasList()
                              : _buildEvList(),
                        ),
                ),
              ],
            ),
          ),
          //BOTTOM NAVIGATION BAR
          AnimatedPositioned(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            left: 16,
            right: 16,
            bottom: 16,
            child: BottomNavBar(
              selected: SezioniNavbar.salvati,
              onSectionSelected: (section) async {
                if (section == SezioniNavbar.mappa) {
                  Navigator.of(context).pop();
                } else if (section == SezioniNavbar.profilo) {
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

  //vista mostrata quando l'utente non ha effettuato l'accesso
  Widget _buildLoggedOutState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.bookmark_border, size: 72, color: Colors.black26),
            const SizedBox(height: 16),
            const Text(
              'Accedi per vedere i tuoi benzinai\ne colonnine salvati',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.black54,
                fontSize: 15,
                fontFamily: 'DMSans',
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const LoginActivity(),
                  ),
                );
                _caricaSalvati(); //ricarico la lista dopo un eventuale login
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE0FF1A),
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
              child: const Text(
                'Accedi',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  //lista dei benzinai salvati
  Widget _buildGasList() {
    if (_benzinaiSalvati.isEmpty) {
      return _buildEmptyState('Nessun benzinaio salvato');
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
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
              price: s.prezzoBenzina != null
                  ? 'B: ${s.prezzoBenzina!.toStringAsFixed(3)}€'
                  : 'B: N.D.',
              secondaryPrice: s.prezzoDiesel != null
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
  Widget _buildEvList() {
    if (_colonnineSalvate.isEmpty) {
      return _buildEmptyState('Nessuna colonnina salvata');
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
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
              price: priceStr.isNotEmpty ? priceStr : 'N/D',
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
  Widget _buildEmptyState(String message) {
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
class _SavedHeader extends StatelessWidget {
  final _SavedTab selectedTab;
  final ValueChanged<_SavedTab> onTabSelected;

  const _SavedHeader({required this.selectedTab, required this.onTabSelected});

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
                  selected: selectedTab == _SavedTab.benzinai,
                  selectedColor: const Color(0xFFE0FF1A),
                  onTap: () => onTabSelected(_SavedTab.benzinai),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ToggleChip(
                  label: 'EV',
                  icon: Icons.bolt,
                  selected: selectedTab == _SavedTab.ev,
                  selectedColor: const Color(0xFF00FFCC),
                  onTap: () => onTabSelected(_SavedTab.ev),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

//widget privato per una singola "pillola" del toggle BENZINAI/EV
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
