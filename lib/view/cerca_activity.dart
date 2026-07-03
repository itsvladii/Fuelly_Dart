import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/benzinaio.dart';
import '../models/benzinaio_repository.dart';
import '../models/colonninaEV.dart';
import '../models/colonninaEV_repository.dart';
import 'components/bottom_navbar.dart';
import 'components/station_card.dart';
import 'dettagli/dettagli_benzinaio.dart';
import 'dettagli/dettagli_colonninaEV.dart';
import 'profilo_activity.dart';
import 'salvati_activity.dart';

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
  'GNL',
];

//oggetto che rappresenta il risultato scelto dall'utente nel pannello "Filtri Avanzati"
class _FiltriAvanzatiResult {
  final _TipoStazioneFiltro tipo;
  final Set<String> carburanti;
  final bool soloOperative;

  const _FiltriAvanzatiResult({
    required this.tipo,
    required this.carburanti,
    required this.soloOperative,
  });
}

//dato "unificato" pronto per essere disegnato in una CardStazione,
//qualunque sia la sorgente (benzinaio o colonnina EV)
class _CardData {
  final String title;
  final String subtitle;
  final String price;
  final String? secondaryPrice;
  final double distanzaKm;
  final Color color;
  final Color accentColor;
  final String? logoAsset;
  final double? prezzoOrdinamento; //usato per il filtro "Benzina economica"
  final VoidCallback onTap;

  const _CardData({
    required this.title,
    required this.subtitle,
    required this.price,
    this.secondaryPrice,
    required this.distanzaKm,
    required this.color,
    required this.accentColor,
    this.logoAsset,
    this.prezzoOrdinamento,
    required this.onTap,
  });
}

//schermata "Cerca": permette di cercare benzinai/colonnine EV per città o brand,
//applicare filtri rapidi (chip) e filtri avanzati (bottom sheet)
class CercaScreen extends StatefulWidget {
  final LatLng
  userLocation; //necessaria per calcolare le distanze e aprire i dettagli

  const CercaScreen({super.key, required this.userLocation});

  @override
  State<CercaScreen> createState() => _CercaScreenState();
}

class _CercaScreenState extends State<CercaScreen> {
  final BenzinaioRepository _gasRepo = BenzinaioRepository();
  final ColonninaEVRepository _evRepo = ColonninaEVRepository();
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true; //booleano per lo stato di caricamento iniziale
  List<Benzinaio> _benzinai = [];
  List<ColonninaEV> _colonnine = [];
  Set<int> _idBenzinaiSalvati =
      {}; //idImpianto dei benzinai salvati dall'utente
  Set<int> _idColonnineSalvate = {}; //ocmId delle colonnine salvate dall'utente

  _FiltroRapido _filtroRapido = _FiltroRapido.tutti; //chip rapida selezionata

  //stato dei filtri avanzati "applicati" (quelli attivi sulla lista)
  _TipoStazioneFiltro _tipoStazione = _TipoStazioneFiltro.benzinai;
  Set<String> _carburantiSelezionati = {};
  bool _soloOperative = false;

  //true se l'utente ha applicato almeno un filtro avanzato (mostra un pallino sull'icona)
  bool get _filtriAvanzatiAttivi =>
      _tipoStazione != _TipoStazioneFiltro.benzinai ||
      _carburantiSelezionati.isNotEmpty ||
      _soloOperative;

  @override
  void initState() {
    super.initState();
    _caricaDati();
    //ricostruisce la lista ad ogni carattere digitato nella barra di ricerca
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  //carica benzinai/colonnine vicini e gli id di quelli salvati dall'utente corrente
  Future<void> _caricaDati() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _gasRepo.fetchBenzinaiVicini(
          lat: widget.userLocation.latitude,
          lon: widget.userLocation.longitude,
        ),
        _evRepo.fetchColonnineVicine(
          lat: widget.userLocation.latitude,
          lon: widget.userLocation.longitude,
        ),
      ]);

      //TODO:da reworkare i TopSalvati, per mostrare le stazioni piu salvate da TUTTI gli utenti, non solo quelle salvate dall'utente corrente
      //se l'utente è loggato, recupero anche i suoi salvati per il filtro "Top salvati"
      final user = Supabase.instance.client.auth.currentUser;
      List<Benzinaio> salvatiGas = [];
      List<ColonninaEV> salvateEv = [];
      if (user != null) {
        final salvatiResults = await Future.wait([
          _gasRepo.fetchBenzinaiSalvati(user.id),
          _evRepo.fetchColonnineSalvate(user.id),
        ]);
        salvatiGas = salvatiResults[0] as List<Benzinaio>;
        salvateEv = salvatiResults[1] as List<ColonninaEV>;
      }

      if (!mounted) return;
      setState(() {
        _benzinai = results[0] as List<Benzinaio>;
        _colonnine = results[1] as List<ColonninaEV>;
        _idBenzinaiSalvati = salvatiGas.map((e) => e.idImpianto).toSet();
        _idColonnineSalvate = salvateEv.map((e) => e.ocmId).toSet();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  //apre il pannello "Filtri Avanzati" e, se l'utente conferma, applica i nuovi filtri
  Future<void> _apriFiltriAvanzati() async {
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
    }
  }

  //costruisce la lista di card da mostrare, applicando ricerca testuale, filtro rapido e filtri avanzati
  List<_CardData> _buildCards() {
    final query = _searchController.text.trim().toLowerCase();
    final isGas = _tipoStazione == _TipoStazioneFiltro.benzinai;
    final List<_CardData> cards = [];

    if (isGas) {
      for (final s in _benzinai) {
        //filtro testuale su comune, provincia, indirizzo e brand
        final matchTesto =
            query.isEmpty ||
            (s.comune?.toLowerCase().contains(query) ?? false) ||
            (s.provincia?.toLowerCase().contains(query) ?? false) ||
            (s.bandiera?.toLowerCase().contains(query) ?? false) ||
            (s.indirizzo?.toLowerCase().contains(query) ?? false);
        if (!matchTesto) continue;

        //filtro "Top salvati"
        if (_filtroRapido == _FiltroRapido.topSalvati &&
            !_idBenzinaiSalvati.contains(s.idImpianto)) {
          continue;
        }

        //filtro carburanti dei filtri avanzati: la stazione deve avere il prezzo
        //per almeno uno dei carburanti selezionati
        if (_carburantiSelezionati.isNotEmpty) {
          final haCarburante = _carburantiSelezionati.any((c) {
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
                //il modello Benzinaio non espone (ancora) il prezzo del GNL
                return false;
            }
          });
          if (!haCarburante) continue;
        }

        final distanzaMetri = Geolocator.distanceBetween(
          widget.userLocation.latitude,
          widget.userLocation.longitude,
          s.latitudine,
          s.longitudine,
        );

        //filtro "Vicino a me": tengo solo le stazioni entro 5 km
        if (_filtroRapido == _FiltroRapido.vicinoAMe && distanzaMetri > 5000) {
          continue;
        }

        //comune + provincia (se presente) come prima riga del sottotitolo
        final comuneLine = [
          s.comune,
          if (s.provincia != null) '(${s.provincia})',
        ].where((e) => e != null && e.isNotEmpty).join(' ');

        final subtitle = [
          comuneLine,
          s.indirizzo,
        ].where((e) => e != null && e.isNotEmpty).join('\n');

        cards.add(
          _CardData(
            title: s.bandiera ?? 'Stazione',
            subtitle: subtitle,
            price: s.prezzoBenzina != null
                ? 'B: ${s.prezzoBenzina!.toStringAsFixed(3)}€'
                : 'B: N.D.',
            secondaryPrice: s.prezzoDiesel != null
                ? 'D: ${s.prezzoDiesel!.toStringAsFixed(3)}€'
                : 'D: N.D.',
            distanzaKm: distanzaMetri / 1000,
            color: const Color(0xFF092E23),
            accentColor: const Color(0xFFE0FF1A),
            logoAsset: s.logoAsset,
            prezzoOrdinamento: s.prezzoBenzina,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => DettagliBenzinaio(
                  station: s,
                  userLocation: widget.userLocation,
                ),
              ),
            ),
          ),
        );
      }
    } else {
      for (final s in _colonnine) {
        final matchTesto =
            query.isEmpty ||
            (s.comune?.toLowerCase().contains(query) ?? false) ||
            (s.provincia?.toLowerCase().contains(query) ?? false) ||
            (s.operatoreNome?.toLowerCase().contains(query) ?? false) ||
            (s.nome?.toLowerCase().contains(query) ?? false) ||
            (s.indirizzo?.toLowerCase().contains(query) ?? false);
        if (!matchTesto) continue;

        if (_filtroRapido == _FiltroRapido.topSalvati &&
            !_idColonnineSalvate.contains(s.ocmId)) {
          continue;
        }

        //filtro "Solo stazioni operative": esclude le colonnine il cui stato
        //segnala chiaramente indisponibilità
        //NB: adattare le stringhe controllate ai valori reali restituiti da OpenChargeMap
        if (_soloOperative) {
          final stato = s.stato?.toLowerCase() ?? '';
          final nonOperativa =
              stato.contains('non') ||
              stato.contains('unavailable') ||
              stato.contains('inactive') ||
              stato.contains('offline');
          if (nonOperativa) continue;
        }

        final distanzaMetri = Geolocator.distanceBetween(
          widget.userLocation.latitude,
          widget.userLocation.longitude,
          s.latitudine,
          s.longitudine,
        );

        if (_filtroRapido == _FiltroRapido.vicinoAMe && distanzaMetri > 5000) {
          continue;
        }

        final subtitle = [
          s.indirizzo,
          '${s.comune ?? ''}, ${s.provincia ?? ''}',
          'Stazione di ricarica elettrica',
        ].where((e) => e != null && e.isNotEmpty).join('\n');

        final kw = s.maxPotenzaKw;
        final kwStr = kw != null ? '${kw.toStringAsFixed(1)} kW' : '';
        final preseStr = s.numPunti != null ? '${s.numPunti} prese' : '';
        final priceStr = [
          kwStr,
          preseStr,
        ].where((e) => e.isNotEmpty).join('   ');

        cards.add(
          _CardData(
            title: s.nome ?? s.operatoreNome ?? 'Colonnina EV',
            subtitle: subtitle,
            price: priceStr.isNotEmpty ? priceStr : 'N/D',
            distanzaKm: distanzaMetri / 1000,
            color: const Color(0xFF0B101E),
            accentColor: const Color(0xFF00FFCC),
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

    //ordinamento: per prezzo crescente se è attivo "Benzina economica" (solo benzinai),
    //altrimenti per distanza crescente
    if (_filtroRapido == _FiltroRapido.benzinaEconomica && isGas) {
      cards.sort((a, b) {
        final pa = a.prezzoOrdinamento;
        final pb = b.prezzoOrdinamento;
        if (pa == null && pb == null) return 0;
        if (pa == null) return 1;
        if (pb == null) return -1;
        return pa.compareTo(pb);
      });
    } else {
      cards.sort((a, b) => a.distanzaKm.compareTo(b.distanzaKm));
    }

    if (_filtroRapido == _FiltroRapido.dieselEconomico && isGas) {
      cards.sort((a, b) {
        final pa = a.secondaryPrice;
        final pb = b.secondaryPrice;
        if (pa == null && pb == null) return 0;
        if (pa == null) return 1;
        if (pb == null) return -1;
        return pa.compareTo(pb);
      });
    }

    return cards;
  }

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Color(0xFF002821),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
    );

    final cards = _isLoading ? <_CardData>[] : _buildCards();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            //HEADER VERDE CON TITOLO E BARRA DI RICERCA
            _HeaderCerca(
              controller: _searchController,
              filtriAttivi: _filtriAvanzatiAttivi,
              onFiltriTap: _apriFiltriAvanzati,
            ),
            const SizedBox(height: 18),
            //CHIP DEI FILTRI RAPIDI
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _ChipRapido(
                    label: 'Tutti',
                    selected: _filtroRapido == _FiltroRapido.tutti,
                    onTap: () =>
                        setState(() => _filtroRapido = _FiltroRapido.tutti),
                  ),
                  const SizedBox(width: 10),
                  _ChipRapido(
                    label: 'Vicino a me',
                    selected: _filtroRapido == _FiltroRapido.vicinoAMe,
                    onTap: () =>
                        setState(() => _filtroRapido = _FiltroRapido.vicinoAMe),
                  ),
                  const SizedBox(width: 10),
                  _ChipRapido(
                    label: 'Top salvati',
                    selected: _filtroRapido == _FiltroRapido.topSalvati,
                    onTap: () => setState(
                      () => _filtroRapido = _FiltroRapido.topSalvati,
                    ),
                  ),
                  const SizedBox(width: 10),
                  _ChipRapido(
                    label: 'Benzina economica',
                    selected: _filtroRapido == _FiltroRapido.benzinaEconomica,
                    onTap: () => setState(
                      () => _filtroRapido = _FiltroRapido.benzinaEconomica,
                    ),
                  ),
                  const SizedBox(width: 10),
                  _ChipRapido(
                    label: 'Diesel economico',
                    selected: _filtroRapido == _FiltroRapido.dieselEconomico,
                    onTap: () => setState(
                      () => _filtroRapido = _FiltroRapido.dieselEconomico,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            //LISTA DEI RISULTATI
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: _caricaDati,
                      child: cards.isEmpty
                          ? _buildListaVuota()
                          : ListView.builder(
                              padding: EdgeInsets.fromLTRB(
                                16,
                                0,
                                16,
                                100 + MediaQuery.of(context).viewPadding.bottom,
                              ),
                              itemCount: cards.length,
                              itemBuilder: (context, index) {
                                final c = cards[index];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: GestureDetector(
                                    onTap: c.onTap,
                                    child: CardStazione(
                                      title: c.title,
                                      subtitle: c.subtitle,
                                      price: c.price,
                                      secondaryPrice: c.secondaryPrice,
                                      color: c.color,
                                      accentColor: c.accentColor,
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

  //vista mostrata quando nessun risultato soddisfa la ricerca/i filtri correnti
  Widget _buildListaVuota() {
    final messaggio =
        _filtroRapido == _FiltroRapido.topSalvati &&
            Supabase.instance.client.auth.currentUser == null
        ? 'Devi effettuare il login per vedere i tuoi salvati'
        : 'Nessun risultato trovato';

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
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

//widget privato per l'header verde con titolo, sottotitolo e barra di ricerca
class _HeaderCerca extends StatelessWidget {
  final TextEditingController controller;
  final bool filtriAttivi;
  final VoidCallback onFiltriTap;

  const _HeaderCerca({
    required this.controller,
    required this.filtriAttivi,
    required this.onFiltriTap,
  });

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
          //TITOLO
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
          //SOTTOTITOLO
          const Text(
            'Cerca il benzinaio adatto alle tue esigenze',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontFamily: 'DMSans',
            ),
          ),
          const SizedBox(height: 20),

          //BARRA DI RICERCA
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
                    //pallino che segnala la presenza di filtri avanzati attivi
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

//widget privato per il singolo chip dei filtri rapidi
class _ChipRapido extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChipRapido({
    required this.label,
    required this.selected,
    required this.onTap,
  });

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

//pannello "Filtri Avanzati" mostrato come bottom sheet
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

class _FiltriAvanzatiSheetState extends State<_FiltriAvanzatiSheet> {
  late _TipoStazioneFiltro _tipo;
  late Set<String> _carburanti;
  late bool _soloOperative;

  @override
  void initState() {
    super.initState();
    _tipo = widget.tipoIniziale;
    _carburanti = {...widget.carburantiIniziali};
    _soloOperative = widget.soloOperativeIniziale;
  }

  //riporta tutti i filtri ai valori di default (non chiude il pannello)
  void _reset() {
    setState(() {
      _tipo = _TipoStazioneFiltro.benzinai;
      _carburanti = {};
      _soloOperative = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      //fa spazio alla tastiera se necessario e rispetta l'area sicura in basso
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
          //MANIGLIA DI TRASCINAMENTO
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

          //TITOLO + RESET
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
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
                onPressed: _reset,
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

          //TIPO DI STAZIONE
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
                  onTap: () =>
                      setState(() => _tipo = _TipoStazioneFiltro.benzinai),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ToggleTipoStazione(
                  label: 'EV',
                  icon: Icons.bolt,
                  selected: _tipo == _TipoStazioneFiltro.ev,
                  selectedColor: const Color(0xFF00FFCC),
                  onTap: () => setState(() => _tipo = _TipoStazioneFiltro.ev),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          //CARBURANTE (rilevante solo per i benzinai)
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

          //OPZIONI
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

          //PULSANTI ANNULLA / APPLICA FILTRI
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

//widget privato per il toggle BENZINAI/EV dei filtri avanzati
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
