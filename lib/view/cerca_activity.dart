import 'dart:async'; // Aggiunto per il Timer (Debounce)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/benzinaio.dart';
import '../models/benzinaio_repository.dart';
import '../models/colonninaEV.dart';
import '../models/colonninaEV_repository.dart';
import 'components/station_card.dart';
import 'dettagli/dettagli_benzinaio.dart';
import 'dettagli/dettagli_colonninaEV.dart';

//filtri rapidi mostrati come chip orizzontali sotto la barra di ricerca
enum _FiltroRapido {
  tutti,
  vicinoAMe,
  topSalvati,
  benzinaEconomica,
  dieselEconomico,
}

//tipo di stazione selezionabile nei filtri avanzati (radio BENZINAI/EV)
enum _TipoStazioneFiltro { benzinai, ev }

//elenco dei carburanti selezionabili nei filtri avanzati (solo per i benzinai)
const List<String> _carburantiFiltrabili = [
  'Benzina',
  'Diesel',
  'GPL',
  'Metano',
];

//oggetto che rappresenta il risultato scelto dall'utente nel pannello "Filtri Avanzati"
class _FiltriAvanzatiResult {
  final _TipoStazioneFiltro tipo; //tipologia di stazione
  final Set<String> carburanti; //lista di carburanti scelti
  final bool soloOperative; //se true, mostra solo le colonnine EV operative

  //costruttore
  const _FiltriAvanzatiResult({
    required this.tipo,
    required this.carburanti,
    required this.soloOperative,
  });
}

//dato "unificato" (sia per benzinai che colonnine) che verrà mostrato attraverso la CardStazione
class _CardData {
  final String title;
  final String subtitle;
  final String prezzoPrimario; //prezzo benzina/numero di prese
  final String?
  prezzoSecondario; //prezzo diesel (opzionale, solo per i benzinai)
  final double distanzaKm; //per il filtro "Vicino a me"
  final Color colorePrimario;
  final Color coloreSecondario;
  final String? logoAsset;
  final double? prezzoOrdinamento; // Usato per il filtro "Benzina economica"
  final double?
  prezzoOrdinamentoDiesel; // Usato per il filtro "Diesel economico"
  final VoidCallback
  onTap; //callback quando l'utente clicca sulla card (apre la schermata di dettaglio)

  //costruttore
  const _CardData({
    required this.title,
    required this.subtitle,
    required this.prezzoPrimario,
    this.prezzoSecondario,
    required this.distanzaKm,
    required this.colorePrimario,
    required this.coloreSecondario,
    this.logoAsset,
    this.prezzoOrdinamento,
    this.prezzoOrdinamentoDiesel,
    required this.onTap,
  });
}

//widget principale per la schermata di ricerca (CercaActivity)
class CercaActivity extends StatefulWidget {
  final LatLng userLocation; //posizione dell'utente

  //costruttore
  const CercaActivity({super.key, required this.userLocation});

  //crea lo stato della schermata di ricerca
  @override
  State<CercaActivity> createState() => _CercaActivityState();
}

//stato della schermata di ricerca
class _CercaActivityState extends State<CercaActivity> {
  final BenzinaioRepository _gasRepo = BenzinaioRepository();
  final ColonninaEVRepository _evRepo = ColonninaEVRepository();
  final TextEditingController _searchController = TextEditingController();

  //timer per il debounce della ricerca (evita di ricalcolare i filtri ad ogni lettera digitata)
  Timer? _debounce;

  bool _isLoading = true; //true se i dati sono in fase di caricamento
  List<Benzinaio> _benzinai = []; //lista dei benzinai caricata dal DB
  List<ColonninaEV> _colonnine = []; //lista delle colonnine EV caricata dal DB
  List<Benzinaio> _topBenzinai = []; //lista dei benzinai più salvati
  List<ColonninaEV> _topColonnine = []; //lista delle colonnine più salvate
  // LISTA CACHATA DEI RISULTATI (evita di ricalcolare tutto ad ogni frame)
  List<_CardData> _filteredCards = [];

  _FiltroRapido _filtroRapido =
      _FiltroRapido.tutti; //filtro rapido attivo (di default "Tutti")
  _TipoStazioneFiltro _tipoStazione = _TipoStazioneFiltro
      .benzinai; //tipo di stazione selezionata nei filtri avanzati (di default "Benzinai")
  Set<String> _carburantiSelezionati =
      {}; //carburanti selezionati nei filtri avanzati (di default vuota)
  bool _soloOperative =
      false; //true se l'utente ha selezionato "Mostra solo colonnine operative" nei filtri avanzati (di default false)

  // Helper per capire se i filtri avanzati sono attivi (per mostrare il pallino giallo sulla barra di ricerca)
  bool get _filtriAvanzatiAttivi =>
      _tipoStazione != _TipoStazioneFiltro.benzinai ||
      _carburantiSelezionati.isNotEmpty ||
      _soloOperative;

  //funzione di inizializzazione (carica i dati dal DB e imposta i listener)
  @override
  void initState() {
    super.initState();
    _caricaDati(); //carica i dati dal DB
    //aggiunto il listener con Debounce
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel(); // Pulisce il timer
    _searchController.dispose(); // Pulisce il controller
    super.dispose();
  }

  //funzione che esegue la ricerca solo quando l'utente smette di digitare per 300ms
  //(questo per evitare di ricalcolare i filtri ad ogni lettera digitata, che sarebbe troppo pesante)
  void _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _applicaFiltri();
    });
  }

  // Helper per cambiare filtro rapido e innescare il calcolo
  void _impostaFiltroRapido(_FiltroRapido filtro) {
    if (_filtroRapido == filtro) return;
    setState(() => _filtroRapido = filtro);
    _applicaFiltri(); //funzione che applica i filtri e aggiorna la lista dei risultati
  }

  //funzione che carica i dati dal DB (benzinai e colonnine EV) e li salva nello stato
  Future<void> _caricaDati() async {
    setState(() => _isLoading = true);
    try {
      //eseguo le chiamate in parallelo per migliorare le prestazioni
      final results = await Future.wait([
        _gasRepo.fetchBenzinaiVicini(
          lat: widget.userLocation.latitude,
          lon: widget.userLocation.longitude,
        ),
        _evRepo.fetchColonnineVicine(
          lat: widget.userLocation.latitude,
          lon: widget.userLocation.longitude,
        ),
        // Carica le stazioni più salvate da tutti gli utenti
        _gasRepo.fetchTopSalvatiBenzinai(),
        _evRepo.fetchTopSalvatiColonnine(),
      ]);

      if (!mounted) return;

      // Aggiorna lo stato con i dati caricati
      _benzinai = results[0] as List<Benzinaio>;
      _colonnine = results[1] as List<ColonninaEV>;
      _topBenzinai = results[2] as List<Benzinaio>;
      _topColonnine = results[3] as List<ColonninaEV>;

      //calcola le card iniziali e ferma il caricamento
      _applicaFiltri();
    } catch (e, st) {
      debugPrint('Errore _caricaDati: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  //funzione che apre il pannello "Filtri Avanzati"
  Future<void> _apriFiltriAvanzati() async {

    //showModalBottomSheet è una funzione di flutter che apre un bottom sheet
    final result = await showModalBottomSheet<_FiltriAvanzatiResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _FiltriAvanzatiSheet(
        tipoIniziale: _tipoStazione,
        carburantiIniziali: _carburantiSelezionati,
        soloOperativeIniziale: _soloOperative,
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _tipoStazione = result.tipo;
        _carburantiSelezionati = result.carburanti;
        _soloOperative = result.soloOperative;
      });
      // Ricalcola le card con i nuovi filtri
      _applicaFiltri();
    }
  }

  //funzione di applicazione dei filtri (ricerca testuale, filtri rapidi e filtri avanzati) e aggiornamento della lista dei risultati
  void _applicaFiltri() {
    final query = _searchController.text
        .trim()
        .toLowerCase(); //ricerca testuale (città, provincia, brand, indirizzo)
    final isGas =
        _tipoStazione ==
        _TipoStazioneFiltro
            .benzinai; //true se l'utente ha selezionato "Benzinai" nei filtri avanzati, false se ha selezionato "EV"
    final List<_CardData> cards = []; //lista temporanea dei risultati filtrati

    // Determina le liste sorgente in base al filtro rapido attivo
    final List<Benzinaio> benzinaiSource =
        _filtroRapido == _FiltroRapido.topSalvati ? _topBenzinai : _benzinai; //lista dei benzinai più salvati o tutti i benzinai
    final List<ColonninaEV> colonnineSource =
        _filtroRapido == _FiltroRapido.topSalvati ? _topColonnine : _colonnine;//lista delle colonnine più salvate o tutte le colonnine EV

    // FILTRO BENZINAI
    if (isGas) {
      //ciclo per ogni benzinaio
      for (final s in benzinaiSource) {
        //FILTRO TESTUALE
        final matchTesto =
            query.isEmpty ||
            (s.comune?.toLowerCase().contains(query) ?? false) ||
            (s.provincia?.toLowerCase().contains(query) ?? false) ||
            (s.bandiera?.toLowerCase().contains(query) ?? false) ||
            (s.indirizzo?.toLowerCase().contains(query) ?? false);

        if (!matchTesto) continue;

        // FILTRO AVANZATO CARBURANTI
        if (_carburantiSelezionati.isNotEmpty) {
          final haCarburante = _carburantiSelezionati.any((c) { //se almeno un carburante è selezionato
            switch (c) {
              case 'Benzina':
                return s.prezzoBenzina != null;
              case 'Diesel':
                return s.prezzoDiesel != null;
              case 'GPL':
                return s.prezzoGpl != null;
              case 'Metano':
                return s.prezzoMetano != null;
              default:
                return false;
            }
          });
          if (!haCarburante) continue;
        }

        // FILTRO RAPIDO "VICINO A ME"

        //calcola la distanza tra l'utente e il benzinaio in metri
        final distanzaMetri = Geolocator.distanceBetween(
          widget.userLocation.latitude,
          widget.userLocation.longitude,
          s.latitudine,
          s.longitudine,
        );

        //se il filtro rapido è "Vicino a me" e la distanza è maggiore di 5km, salta questo benzinaio
        if (_filtroRapido == _FiltroRapido.vicinoAMe && distanzaMetri > 5000) {
          continue;
        }

        //comune+provincia
        //(creo una lista provvisoria con comune e provincia, poi la concateno)
        final comuneLine = [
          s.comune,
          if (s.provincia != null) '(${s.provincia})',
        ].where((e) => e != null && e.isNotEmpty).join(' ');

        //comune+provincia+indirizzo
        final subtitle = [
          comuneLine,
          s.indirizzo,
        ].where((e) => e != null && e.isNotEmpty).join('\n');

        //alla lista di Widget _CardData aggiungo una nuova card con il benzinaio che ha passatto tutti i filtri
        cards.add(
          _CardData(
            title: s.bandiera ?? 'Stazione',
            subtitle: subtitle,
            prezzoPrimario: s.prezzoBenzina != null
                ? 'B: ${s.prezzoBenzina!.toStringAsFixed(3)}€'
                : 'B: N.D.',
            prezzoSecondario: s.prezzoDiesel != null
                ? 'D: ${s.prezzoDiesel!.toStringAsFixed(3)}€'
                : 'D: N.D.',
            distanzaKm: distanzaMetri / 1000,
            colorePrimario: const Color(0xFF092E23),
            coloreSecondario: const Color(0xFFE0FF1A),
            logoAsset: s.logoAsset,
            prezzoOrdinamento: s.prezzoBenzina,
            prezzoOrdinamentoDiesel: s.prezzoDiesel,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => DettagliBenzinaio( //mi sposto alla schermata di dettaglio del benzinaio al click sulla card
                  station: s,
                  userLocation: widget.userLocation,
                ),
              ),
            ),
          ),
        );
      }
    } else {
      //se non è un benzinaio, è una colonnina EV
      //ciclo per ogni colonnina EV
      for (final s in colonnineSource) {
        //FILTRO TESTUALE
        final matchTesto =
            query.isEmpty ||
            (s.comune?.toLowerCase().contains(query) ?? false) ||
            (s.provincia?.toLowerCase().contains(query) ?? false) ||
            (s.operatoreNome?.toLowerCase().contains(query) ?? false) ||
            (s.nome?.toLowerCase().contains(query) ?? false) ||
            (s.indirizzo?.toLowerCase().contains(query) ?? false);

        if (!matchTesto) continue;

        // FILTRO AVANZATO SOLO OPERATIVI
        if (_soloOperative) {
          // Una stazione è operativa se ha almeno un connettore E tutti i connettori sono operativi.
          if (s.connettori.isEmpty) {
            continue; // Non operativa se non ha connettori.
          }
          final tuttiOperativi = s.connettori.every((c) {
            final stato = c.stato?.toLowerCase() ?? '';
            // Un connettore NON è operativo se il suo stato contiene parole chiave negative.
            final nonOperativo =
                stato.contains('planned') ||
                stato.contains('partly') ||
                stato.contains('unknown') ||
                stato.contains('temporarly');
            return !nonOperativo;
          });
          if (!tuttiOperativi) continue;
        }

        // FILTRO RAPIDO "VICINO A ME"
        final distanzaMetri = Geolocator.distanceBetween(
          widget.userLocation.latitude,
          widget.userLocation.longitude,
          s.latitudine,
          s.longitudine,
        );

        if (_filtroRapido == _FiltroRapido.vicinoAMe && distanzaMetri > 5000) {
          continue;
        }

        //comune+provincia
        final locationParts = [
          s.comune,
          s.provincia,
        ].where((p) => p != null && p.isNotEmpty).join(', ');

        final subtitle = [
          s.indirizzo,
          locationParts,
          'Stazione di ricarica elettrica',
        ].where((e) => e != null && e.isNotEmpty).join('\n');

        //potenza e numero di prese
        final kwStr = s.maxPotenzaKw != null
            ? '${s.maxPotenzaKw!.toStringAsFixed(1)} kW'
            : '';
        final preseStr = s.numPunti != null ? '${s.numPunti} prese' : '';
        final priceStr = [
          kwStr,
          preseStr,
        ].where((e) => e.isNotEmpty).join('   ');

        //alla lista di Widget _CardData aggiungo una nuova card con la colonnina che ha passatto tutti i filtri
        cards.add(
          _CardData(
            title: s.nome ?? s.operatoreNome ?? 'Colonnina EV',
            subtitle: subtitle,
            prezzoPrimario: priceStr.isNotEmpty ? priceStr : 'N/D',
            distanzaKm: distanzaMetri / 1000,
            colorePrimario: const Color(0xFF0B101E),
            coloreSecondario: const Color(0xFF00FFCC),
            logoAsset: s.logoAsset,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => DettagliColonninaEV(
                  station: s,
                  userLocation: widget.userLocation,
                ),
              ),
            ),
          ),
        );
      }
    }

    //FILTRO RAPIDO "BENZINA ECONOMICA" O "DIESEL ECONOMICO"
    if (_filtroRapido == _FiltroRapido.benzinaEconomica && isGas) {
      //ordino le cards in base al prezzo di benzina
      cards.sort((a, b) {
        //2 prezzi da confrontare
        final pa = a.prezzoOrdinamento;
        final pb = b.prezzoOrdinamento;
        //mi asssicuro che non siano null (in quel caso faccio un "sorting manuale")
        if (pa == null && pb == null) return 0;
        if (pa == null) return 1;
        if (pb == null) return -1;
        //confronto e ordino i prezzi se sono entrambi definiti
        return pa.compareTo(pb);
      });
    } else if (_filtroRapido == _FiltroRapido.dieselEconomico && isGas) {
      cards.sort((a, b) {
        final pa = a.prezzoOrdinamentoDiesel;
        final pb = b.prezzoOrdinamentoDiesel;
        if (pa == null && pb == null) return 0;
        if (pa == null) return 1;
        if (pb == null) return -1;
        return pa.compareTo(pb);
      });
    } else if (_filtroRapido != _FiltroRapido.topSalvati) {
      // ORDINA PER DISTANZA SOLO SE NON SIAMO NEL FILTRO TOP SALVATI
      cards.sort((a, b) => a.distanzaKm.compareTo(b.distanzaKm));
    }

    // Aggiorna lo stato solo alla fine per ridisegnare la UI
    if (mounted) {
      setState(() {
        _filteredCards = cards;
        _isLoading = false;
      });
    }
  }

  //funzione di costruzione dell'interfaccia utente della schermata di ricerca
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      // Impedisce il ridimensionamento della schermata con la tastiera
      resizeToAvoidBottomInset: false,
      body: SafeArea( //widget per includere altri widget all'interno di uno scaffold
        bottom: false,
        child: Column(
          children: [
            // HEADER VERDE CON TITOLO E BARRA DI RICERCA
            _HeaderCerca(
              controller: _searchController,
              filtriAttivi: _filtriAvanzatiAttivi,
              onFiltriTap: _apriFiltriAvanzati,
            ),
            const SizedBox(height: 18),

            // CHIP DEI FILTRI RAPIDI
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _ChipRapido(
                    label: 'Tutti',
                    selected: _filtroRapido == _FiltroRapido.tutti,
                    onTap: () => _impostaFiltroRapido(_FiltroRapido.tutti),
                  ),
                  const SizedBox(width: 10),
                  _ChipRapido(
                    label: 'Vicino a me',
                    selected: _filtroRapido == _FiltroRapido.vicinoAMe,
                    onTap: () => _impostaFiltroRapido(_FiltroRapido.vicinoAMe),
                  ),
                  const SizedBox(width: 10),
                  _ChipRapido(
                    label: 'Top salvati',
                    selected: _filtroRapido == _FiltroRapido.topSalvati,
                    onTap: () => _impostaFiltroRapido(_FiltroRapido.topSalvati),
                  ),
                  const SizedBox(width: 10),
                  if (_tipoStazione == _TipoStazioneFiltro.benzinai) ...[
                    _ChipRapido(
                      label: 'Benzina economica',
                      selected: _filtroRapido == _FiltroRapido.benzinaEconomica,
                      onTap: () =>
                          _impostaFiltroRapido(_FiltroRapido.benzinaEconomica),
                    ),
                    const SizedBox(width: 10),
                    _ChipRapido(
                      label: 'Diesel economico',
                      selected: _filtroRapido == _FiltroRapido.dieselEconomico,
                      onTap: () =>
                          _impostaFiltroRapido(_FiltroRapido.dieselEconomico),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),

            // LISTA DEI RISULTATI OTTIMIZZATA
            Expanded(
              child: _isLoading //se i dati sono in fase di caricamento
                  ? const Center(child: CircularProgressIndicator()) //mostra un caricamento
                  : RefreshIndicator( //widget per gestire l'aggiornamento della lista
                      onRefresh: _caricaDati, //funzione di refresh
                      child: _filteredCards.isEmpty
                          ? _buildListaVuota()
                          : ListView.builder( //mostra la lista dei risultati filtrati
                              padding: EdgeInsets.fromLTRB(
                                16,
                                0,
                                16,
                                100 + MediaQuery.of(context).viewPadding.bottom,
                              ),
                              itemCount: _filteredCards.length,
                              itemBuilder: (context, index) {
                                final c = _filteredCards[index];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: GestureDetector( //gestisce il click sulla card
                                    onTap: c.onTap, //chiamata alla funzione di dettaglio
                                    child: CardStazione( //mostra la card con i dati del benzinaio/colonnina
                                      titolo: c.title,
                                      indirizzo: c.subtitle,
                                      prezzoPrimario: c.prezzoPrimario,
                                      prezzoSecondario: c.prezzoSecondario,
                                      colorePrimario: c.colorePrimario,
                                      coloreSecondario: c.coloreSecondario,
                                      logoAsset: c.logoAsset,
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  //funzione di costruzione della "lista vuota"
  Widget _buildListaVuota() {
    const messaggio = 'Nessun risultato trovato';

    return LayoutBuilder( //widget per gestire la dimensione della schermata
      builder: (context, constraints) => SingleChildScrollView( //widget per gestire lo scroll della lista
        physics: const AlwaysScrollableScrollPhysics(), //non scrolla automaticamente
        child: ConstrainedBox( //widget per gestire la dimensione della schermata
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28.0),
              child: Text(
                messaggio,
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

// Widget privato per l'header verde con titolo, sottotitolo e barra di ricerca
class _HeaderCerca extends StatelessWidget {
  final TextEditingController controller;
  final bool filtriAttivi;
  final VoidCallback onFiltriTap;

  const _HeaderCerca({
    required this.controller,
    required this.filtriAttivi,
    required this.onFiltriTap,
  });

  //widget di costruzione dell'header verde con titolo, sottotitolo e barra di ricerca
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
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
          const Text(
            'Cerca',
            style: TextStyle(
              color: Color(0xFFE0FF1A),
              fontSize: 32,
              fontWeight: FontWeight.bold,
              fontFamily: 'Chakra Petch',
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Cerca il benzinaio adatto alle tue esigenze',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontFamily: 'DMSans',
            ),
          ),
          const SizedBox(height: 20),
          Material(
            borderRadius: BorderRadius.circular(18),
            elevation: 6,
            color: Colors.white,
            child: TextField(
              controller: controller,
              style: const TextStyle(fontFamily: 'DMSans', fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Cerca città o brand...',
                hintStyle: const TextStyle(
                  fontFamily: 'DMSans',
                  color: Colors.black45,
                ),
                prefixIcon: const Icon(Icons.search, color: Colors.black54),
                suffixIcon: Stack(
                  alignment: Alignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.tune, color: Colors.black54),
                      onPressed: onFiltriTap,
                    ),
                    if (filtriAttivi)
                      Positioned(
                        right: 10,
                        top: 10,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFFE0FF1A),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Widget privato per il singolo chip dei filtri rapidi
class _ChipRapido extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChipRapido({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  //widget di costruzione del singolo chip dei filtri rapidi
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE0FF1A) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? const Color(0xFFE0FF1A) : const Color(0xFF002821),
            width: 1.4,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Chakra Petch',
            fontSize: 13,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            color: const Color(0xFF002821),
          ),
        ),
      ),
    );
  }
}

// Pannello "Filtri Avanzati" mostrato come bottom sheet
class _FiltriAvanzatiSheet extends StatefulWidget {
  final _TipoStazioneFiltro tipoIniziale;
  final Set<String> carburantiIniziali;
  final bool soloOperativeIniziale;

  const _FiltriAvanzatiSheet({
    required this.tipoIniziale,
    required this.carburantiIniziali,
    required this.soloOperativeIniziale,
  });

  @override
  State<_FiltriAvanzatiSheet> createState() => _FiltriAvanzatiSheetState();
}

//stato del pannello "Filtri Avanzati"
class _FiltriAvanzatiSheetState extends State<_FiltriAvanzatiSheet> {
  late _TipoStazioneFiltro
  _tipo; //tipo di stazione selezionato nei filtri avanzati
  late Set<String> _carburanti; //carburanti selezionati nei filtri avanzati
  late bool
  _soloOperative; //booleano per le colonnine con connettori solo operativi

  //inizializzazione dello stato
  @override
  void initState() {
    super.initState();
    _tipo = widget.tipoIniziale;
    _carburanti = {...widget.carburantiIniziali};
    _soloOperative = widget.soloOperativeIniziale;
  }

  //funzione di reset dello stato
  void _reset() {
    setState(() {
      _tipo = _TipoStazioneFiltro.benzinai;
      _carburanti = {};
      _soloOperative = false;
    });
  }

  //WIDGET "FILTRI AVANZATI"
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom:
            MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.of(context).viewPadding.bottom +
            20,
        left: 24,
        right: 24,
        top: 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.black12,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              //TITOLO E PULSANTE RESET
              const Text(
                'Filtri Avanzati',
                style: TextStyle(
                  fontFamily: 'Chakra Petch',
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF002821),
                ),
              ),
              TextButton(
                onPressed: _reset, //pulsante di RESET
                child: const Text(
                  'Reset',
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    color: Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 32),
          //PULSANTE TIPO DI STAZIONE
          const Text(
            'TIPO DI STAZIONE',
            style: TextStyle(
              fontFamily: 'Chakra Petch',
              fontSize: 12,
              fontStyle: FontStyle.italic,
              letterSpacing: 0.5,
              color: Colors.black45,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ToggleTipoStazione(
                  label: 'BENZINAI',
                  icon: Icons.local_gas_station,
                  selected: _tipo == _TipoStazioneFiltro.benzinai,
                  selectedColor: const Color(0xFFE0FF1A),
                  onTap: () => setState(() {
                    _tipo = _TipoStazioneFiltro.benzinai;
                    _soloOperative = false; // Resetta filtro specifico per EV
                  }),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ToggleTipoStazione(
                  label: 'EV',
                  icon: Icons.bolt,
                  selected: _tipo == _TipoStazioneFiltro.ev,
                  selectedColor: const Color(0xFF00FFCC),
                  onTap: () => setState(() {
                    _tipo = _TipoStazioneFiltro.ev;
                    _carburanti
                        .clear(); // Resetta filtro specifico per benzinai
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (_tipo == _TipoStazioneFiltro.benzinai) ...[
            const Text(
              'CARBURANTE',
              style: TextStyle(
                fontFamily: 'Chakra Petch',
                fontSize: 12,
                fontStyle: FontStyle.italic,
                letterSpacing: 0.5,
                color: Colors.black45,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _carburantiFiltrabili.map((c) {
                final selected = _carburanti.contains(c);
                return GestureDetector(
                  onTap: () => setState(() {
                    if (selected) {
                      _carburanti.remove(c);
                    } else {
                      _carburanti.add(c);
                    }
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xFFE0FF1A) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? const Color(0xFFE0FF1A)
                            : Colors.black26,
                      ),
                    ),
                    child: Text(
                      c,
                      style: TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 13,
                        fontWeight: selected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
          ],
          //PULSANTE SOLO OPERATIVI
          const Text(
            'OPZIONI',
            style: TextStyle(
              fontFamily: 'Chakra Petch',
              fontSize: 12,
              fontStyle: FontStyle.italic,
              letterSpacing: 0.5,
              color: Colors.black45,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Solo stazioni operative',
                      style: TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Escludi stazioni di ricarica EV non disponibili',
                      style: TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 12,
                        color: Colors.black45,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _soloOperative,
                activeThumbColor: const Color(0xFFE0FF1A),
                onChanged: (v) => setState(() => _soloOperative = v),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: const BorderSide(color: Colors.black26),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'ANNULLA',
                    style: TextStyle(
                      fontFamily: 'Chakra Petch',
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(
                    _FiltriAvanzatiResult(
                      tipo: _tipo,
                      carburanti: _carburanti,
                      soloOperative: _soloOperative,
                    ),
                  ),
                  //PULSANTE APPLICA FILTRI
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE0FF1A),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'APPLICA FILTRI',
                    style: TextStyle(
                      fontFamily: 'Chakra Petch',
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Widget privato per il toggle BENZINAI/EV dei filtri avanzati
class _ToggleTipoStazione extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _ToggleTipoStazione({
    required this.label,
    required this.icon,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  //WIDGET DEL TOGGLE BENZINAI/EV
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: selected ? selectedColor : Colors.white,
          borderRadius: BorderRadius.circular(14),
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
                fontFamily: 'Chakra Petch',
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
