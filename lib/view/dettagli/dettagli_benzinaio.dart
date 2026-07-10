import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vector_graphics/vector_graphics.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/benzinaio.dart';
import '../../models/benzinaio_repository.dart';
import '../components/dettagli_stazioni.dart';

/// Metodo di utilità per associare ad ogni tipo di carburante un colore.
Color _coloreCarburante(String nome) {
  final n = nome.toLowerCase();
  if (n.contains('diesel') || n.contains('gasolio')) {
    return const Color(0xFF424242);
  }
  if (n.contains('hvo') || n.contains('rehvo')) {
    return const Color(0xFF76FF03);
  }
  if (n.contains('benzina')) {
    return const Color(0xFF2E7D32);
  }
  if (n.contains('gpl') || n.contains('lpg')) {
    return const Color(0xFF00574B);
  }
  if (n.contains('metano') || n.contains('gnc')) {
    return const Color(0xFF01579B);
  }
  if (n.contains('gnl') || n.contains('lng')) {
    return const Color(0xFF00B8D4);
  }
  return Colors.black;
}

/// Costruisce il testo da condividere per un benzinaio.
String _shareTextBuilderGas(Benzinaio station) {
  final sb = StringBuffer();//oggetto StringBuffer per costruire il testo da condividere
  sb.writeln('⛽ *${station.bandiera ?? 'Stazione'}*');
  sb.writeln('📍 ${station.indirizzo ?? ''}, ${station.comune ?? ''}\n');

  if (station.prezzoBenzina != null && station.prezzoBenzina! > 0) {
    sb.writeln('🟢 Benzina: ${station.prezzoBenzina!.toStringAsFixed(3)}€');
  }
  if (station.prezzoDiesel != null && station.prezzoDiesel! > 0) {
    sb.writeln('🟠 Diesel: ${station.prezzoDiesel!.toStringAsFixed(3)}€');
  }
  if (station.prezzoGpl != null && station.prezzoGpl! > 0) {
    sb.writeln('🟣 GPL: ${station.prezzoGpl!.toStringAsFixed(3)}€');
  }
  if (station.prezzoMetano != null && station.prezzoMetano! > 0) {
    sb.writeln('🔵 Metano: ${station.prezzoMetano!.toStringAsFixed(3)}€');
  }

  sb.writeln('\nGuarda su Google Maps:');
  sb.write(
    'https://www.google.com/maps/search/?api=1&query=${station.latitudine},${station.longitudine}',
  );

  return sb.toString();
}

// ==========================================
// WIDGET DETTAGLI PER BENZINAI
// ==========================================

class DettagliBenzinaio extends StatefulWidget {
  final Benzinaio station; //benzinaio
  final LatLng userLocation; //posizione dell'utente

  //colori per l'header
  static const Color headerColor = Color(0xFF002821);
  static const Color accentColor = Color(0xFFE0FF1A);

  //costruttore del widget
  const DettagliBenzinaio({
    super.key,
    required this.station,
    required this.userLocation,
  });

  @override
  State<DettagliBenzinaio> createState() => _DettagliBenzinaioState();
}

class _DettagliBenzinaioState extends State<DettagliBenzinaio> {
  final BenzinaioRepository _repo = BenzinaioRepository(); //repository dei benzinai

  bool _isSaved = false; //true se il benzinaio è già nei salvati dell'utente
  bool _isTogglingBookmark = false; //true mentre la chiamata al DB è in corso

  //funzione di inizializzazione, verifico subito se il benzinaio è già salvato tramite _verificaSalvato()
  @override
  void initState() {
    super.initState();
    _verificaSalvato();
  }

  //metodo asincrono privato che controlla se il benzinaio è già salvato dall'utente corrente
  Future<void> _verificaSalvato() async
  {
    final user = Supabase.instance.client.auth.currentUser; //l'utente corrente

    if (user == null) return; //se l'utente non è loggato, esco subito

    try {
      //tramite il repository dei benzinai, verifico se il benzinaio è già salvato dall'utente corrente tramite
      //il metodo verificaSalvatoBenzinaio, che ritorna un booleano (await serve per attendere il risultato della chiamata asincrona)
      final saved = await _repo.verificaSalvatoBenzinaio(user.id, widget.station.idImpianto,);

      //se il widget è ancora montato (quindi ancora "attivo"), aggiorno lo stato del widget con il risultato della verifica
      if (mounted) setState(() => _isSaved = saved);
    }
    //se c'è un errore nella chiamata al DB, mostro un messaggio di errore tramite uno SnackBar
    catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Errore nel caricamento dei dati.')),
        );
      }
    }
  }

  //metodo privato asincrono che aggiunge o rimuove il benzinaio dai salvati
  Future<void> _salvaBenzinaio() async {
    final user = Supabase.instance.client.auth.currentUser; //l'utente corrente

    //se l'utente non è loggato, mostro un messaggio di errore
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Devi effettuare il login per salvare.')),
      );
      return;

    } else {
      //se l'utente è loggato, mostro un indicatore di caricamento e chiamo il metodo toggleSalvatoBenzinaio del repository dei benzinai
      setState(() => _isTogglingBookmark = true);

      try {
        //effettuo la chiamata al DB per aggiungere o rimuovere il benzinaio dai salvati dell'utente corrente
        //tramite il repo con il suo metodo toggleSalvatoBenzinaio (riporta un booleano che indica il nuovo stato di salvataggio del benzinaio)
        final nowSaved = await _repo.toggleSalvatoBenzinaio(
          user.id,
          widget.station.idImpianto,
        );
        //se il widget è ancora montato (quindi ancora "attivo"), aggiorno lo stato del widget con il risultato della chiamata al DB
        if (mounted) {
          setState(() => _isSaved = nowSaved);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                //in base al risultato della chiamata al DB, mostro un messaggio di successo o di errore
                nowSaved ? 'Aggiunto ai salvati.' : 'Rimosso dai salvati.',
              ),
              duration: const Duration(seconds: 1),
            ),
          );
        }
      } catch (_) {
        //se la chiamata al DB ha avuto un errore, mostro un messaggio di errore
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Errore. Riprova.')));
        }
      } finally {
        if (mounted) setState(() => _isTogglingBookmark = false);
      }
    }
  }

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    //calcolo della distanza tra l'utente e la stazione
    final double distanceMeters = Geolocator.distanceBetween(
      widget.userLocation.latitude,
      widget.userLocation.longitude,
      widget.station.latitudine,
      widget.station.longitudine,
    );

    //tutto il widget è contenuto in un DefaultTabController per gestire le tab
    return DefaultTabController(
      length: 2, //numero di tab
      child: Scaffold(
        backgroundColor: Colors.white, //colore dello sfondo
        //APP BAR (pulsante indietro, salvataggio, condivisione ect.)
        appBar: AppBar(
          backgroundColor: DettagliBenzinaio.headerColor,
          elevation: 0,
          //pulsante indietro
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            //pulsante condivisione
            IconButton(
              icon: const Icon(Icons.share, color: Colors.white),
              onPressed: () => SharePlus.instance.share(
                ShareParams(text: _shareTextBuilderGas(widget.station)),
              ),
            ),
            //pulsante salvataggio (in base allo stato di _isSaved, mostro l'icona del bookmark pieno o vuoto)
            //se _isTogglingBookmark è true, mostro un indicatore di caricamento
            _isTogglingBookmark
                ? const Padding( //Padding per centrare l'indicatore di caricamento
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator( //indicatore di caricamento
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                  )
                : IconButton( //pulsante con bookmark
                    icon: Icon(
                      _isSaved ? Icons.bookmark : Icons.bookmark_border,
                      color: _isSaved
                          ? DettagliBenzinaio.accentColor
                          : Colors.white,
                    ),
                    onPressed: _salvaBenzinaio, //richiamo la funzione al click dell'icona
                  ),
          ],
        ),
        //CORPO DEL WIDGET
        body: Column(
          children: [
            // --- HEADER ---
            //header della schermata (generato dal widget HeaderDettagliStazione su dettagli_stazioni.dart)
            HeaderDettagliStazione(
              title: widget.station.bandiera ?? 'Stazione Sconosciuta',
              address: widget.station.indirizzo ?? '',
              city: widget.station.comune ?? '',
              distanceLabel: formattaDistanza(distanceMeters),
              logoAsset: widget.station.logoAsset,
              headerColor: DettagliBenzinaio.headerColor,
              accentColor: DettagliBenzinaio.accentColor,
            ),

            // --- TAB BAR ---
            Container(
              color: DettagliBenzinaio.headerColor,
              child: TabBar(
                indicatorColor: DettagliBenzinaio
                    .accentColor, //colore della linea sotto la tab selezionata
                indicatorWeight: 3,
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: DettagliBenzinaio
                    .accentColor, //colore del testo della tab selezionata
                unselectedLabelColor: Colors.white54,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  fontFamily: 'Chakra Petch',
                  fontStyle: FontStyle.italic,
                ),
                //definizione delle tab
                tabs: const [
                  Tab(text: 'PREZZI'),
                  Tab(text: 'INFO'),
                ],
              ),
            ),

            // --- TAB VIEWS (contenuto delle tab) ---
            Expanded(
              child: TabBarView(
                //tabview che contiene i contenuti delle tab, associato al controller (DefaultTabController)
                //(infatti le dimensioni di TabBarView e DefaultTabController devono essere uguali)
                children: [
                  //tab prezzi
                  _ListaCarburanti(
                    benzinaio: widget.station,
                    accentColor: DettagliBenzinaio.accentColor,
                  ),
                  //tab info
                  _InfoBenzinaio(
                    station: widget.station,
                    headerColor: DettagliBenzinaio.headerColor,
                    accentColor: DettagliBenzinaio.accentColor,
                  ),
                ],
              ),
            ),
          ],
        ),
        //PULSANTE "OTTIENI INDICAZIONI" (contenuto in una bottom navigation bar)
        bottomNavigationBar: SafeArea( //bottom navigation bar
          child: Padding( //padding per centrare il pulsante
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child:
                  //pulsante "Ottieni indicazioni" (generato dal widget BottoneOttieniIndicazioni su dettagli_stazioni.dart)
                  BottoneOttieniIndicazioni(
                    //azione da eseguire al click sul pulsante "Ottieni indicazioni"
                    //(apro Google Maps con le coordinate della stazione con la funzione apriDirezioniGoogleMaps su dettagli_stazioni.dart)
                    onPressed: () => apriDirezioniGoogleMaps(
                      context,
                      widget.station.latitudine,
                      widget.station.longitudine,
                    ),
                    backgroundColor: DettagliBenzinaio.accentColor,
                    foregroundColor: DettagliBenzinaio.headerColor,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

//widget privato per la lista di prezzi della stazione
class _ListaCarburanti extends StatefulWidget {
  final Benzinaio benzinaio; //dati della stazione
  final Color accentColor; //colore "secondario"

  //costruttore del widget
  const _ListaCarburanti({required this.benzinaio, required this.accentColor});

  //metodo di costruzione dello stato del widget
  @override
  State<_ListaCarburanti> createState() => _ListaCarburantiState();
}

//stato del widget _ListaCarburanti
class _ListaCarburantiState extends State<_ListaCarburanti> {
  bool _isServito =
      false; //booleano per verificare se il servito è attivo o meno
  final BenzinaioRepository _repo =
      BenzinaioRepository(); //repository dei benzinai
  List<PrezzoCarburante>? _prezzi; //lista di prezzi
  List<MediaRegionale> _medie = []; //lista di medie regionali
  String? _errore; //stringa di errore

  static const double _sogliaInMedia =
      0.0005; //soglia minima per la comparazione della media regionale

  //funzione di inizializzazione del widget (vado subito a caricare i prezzi)
  @override
  void initState() {
    super.initState();
    _loadPrezzi();
  }

  //metodo privato asincrono di caricamento dei prezzi dal repository
  Future<void> _loadPrezzi() async {
    try {
      //carico i prezzi e le medie in parallelo
      final results = await Future.wait([
        _repo.fetchPrezziByBenzinaio(widget.benzinaio.idImpianto),
        _repo.fetchMedieRegionaliByProvincia(widget.benzinaio.provincia),
      ]);
      if (mounted) {
        //aggiorno lo stato del widget con i nuovi dati
        setState(() {
          _prezzi = results[0] as List<PrezzoCarburante>;
          _medie = results[1] as List<MediaRegionale>;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errore = 'Impossibile caricare i prezzi');
      }
    }
  }

  //metodo di fetching della media regionale del carburante dato in input (se esiste)
  MediaRegionale? _trovaMediaRegionale(PrezzoCarburante prezzo) {
    //ciclo per ogni media nella lista di medie regionali
    for (final media in _medie) {
      //se la media e il prezzo è per il self e il nome del carburante della media è uguale a quello del carburante dato in input
      //ritorno la media stessa
      if (media.isSelf == prezzo.isSelf &&
          media.tipologia.trim().toLowerCase() ==
              prezzo.descCarburante.trim().toLowerCase()) {
        return media;
      }
    }
    //altrimenti ritorno null
    return null;
  }

  //metodo principale di costruzione dell'UI
  //WIDGET DELLE POMPE PER LO SPECIFICO BENZINAIO
  @override
  Widget build(BuildContext context) {
    //contenitore principale (SingleChildScrollView ci permette di scorrere il contenuto)
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0), //padding
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment
                .spaceBetween, //allignemento dei figli rispetto all'asse x di Row
            children: [
              const Text(
                //titoletto
                'POMPE DISPONIBILI',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  fontFamily: 'Chakra Petch',
                ),
              ),
              Row(
                children: [
                  const Text(
                    'Servito',
                    style: TextStyle(
                      color: Colors.black54,
                      fontFamily: 'Chakra Petch',
                    ),
                  ),
                  const SizedBox(width: 8),
                  //switch per abilitare/disabilitare il self-service
                  Switch(
                    value: _isServito, //valore associato allo switch
                    onChanged: (val) => setState(
                      () => _isServito = val,
                    ), //azione da eseguire al cambio dello switch
                    activeThumbColor: Colors.black,
                    activeTrackColor: widget.accentColor,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _preparaContenutoListaCarburante(), //richiamo il widget per la creazione del UI del contenuto
        ],
      ),
    );
  }

  //widget che "prepara" il contenuto della lista di prezzi
  Widget _preparaContenutoListaCarburante() {
    //gestione degli errori
    if (_errore != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 32),
        child: Text(_errore!, style: const TextStyle(color: Colors.redAccent)),
      );
    }

    if (_prezzi == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    //filtraggio della lista di prezzi tramite il valore di _isServito
    //(se l'utente vuole i prezzi self, la condizione diventa p.isSelf == true
    //(vengono restituiti solo i prezzi self) altrimenti p.isSelf == false
    //(vengono restituiti solo i prezzi serviti))
    final filtrati = _prezzi!.where((p) => p.isSelf == !_isServito).toList();

    //ordino i prezzi filtrati per ordine alfabetico
    filtrati.sort((a, b) => a.descCarburante.compareTo(b.descCarburante));

    //se la lista è vuota, ritorno un messaggio
    if (filtrati.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 32),
        child: Text(
          !_isServito
              ? 'Nessun prezzo self-service disponibile.'
              : 'Nessun prezzo servito disponibile.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.black54),
        ),
      );
    }
    //altrimenti ritorno la lista di prezzi filtrati
    return Column(children: filtrati.map(_buildCardBenzinaio).toList());
  }

  //widget che crea una CARD PER OGNI PREZZO DEL CARBURANTE
  Widget _buildCardBenzinaio(PrezzoCarburante prezzo) {
    final media = _trovaMediaRegionale(prezzo); //media regionale
    Color?
    trendColor; //colore del "trend" (rosso se il carburante costa piu della media, verde altrimenti)
    IconData? trendIcon; //icona del trend
    String? trendLabel; //testo del trend

    //gestione del trend
    if (media != null) {

      final delta = prezzo.prezzo - media.prezzoMedio; //differenza tra il prezzo del carburante e la media regionale

      //se la differenza è maggiore della soglia, il carburante costa più della media regionale
      //altrimenti il carburante costa meno della media regionale
      if (delta > _sogliaInMedia) {
        trendColor = Colors.red;
        trendIcon = Icons.arrow_drop_up;
        trendLabel = '+${delta.toStringAsFixed(3).replaceAll('.', ',')}';
      } else if (delta < -_sogliaInMedia) {
        trendColor = Colors.green;
        trendIcon = Icons.arrow_drop_down;
        trendLabel = '-${delta.abs().toStringAsFixed(3).replaceAll('.', ',')}';
      } else {
        trendColor = Colors.grey;
        trendIcon = null;
        trendLabel = '=0,000';
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12), //margine inferiore
      padding: const EdgeInsets.all(16), //padding
      decoration: BoxDecoration(
        //stile della card
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black),
      ),
      child: Row(
        children: [
          VectorGraphic(
            //icona del carburante
            loader: const AssetBytesLoader('assets/icons/gas/fuel_pump.vec'),
            width: 30,
            height: 30,
            colorFilter: ColorFilter.mode(
              _coloreCarburante(
                prezzo.descCarburante,
              ), //colore in base al carburante
              BlendMode.srcIn,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment
                  .start, //allignemento dei figli rispetto all'asse x di Column
              children: [
                Text(
                  //nome del carburante
                  prezzo.descCarburante,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black,
                    fontFamily: 'DMSans',
                  ),
                ),
                Text(
                  //prezzo del carburante
                  '${prezzo.prezzo.toStringAsFixed(3)} €',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Chakra Petch',
                  ),
                ),
              ],
            ),
          ),
          if (trendLabel != null)
            Column(
              //trend del carburante (se esiste)
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (trendIcon != null)
                  Icon(trendIcon, color: trendColor, size: 20),
                Text(
                  trendLabel,
                  style: TextStyle(
                    color: trendColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

//widget privato per il tab "INFO" della schermata di dettaglio di un benzinaio
class _InfoBenzinaio extends StatefulWidget {
  final Benzinaio station; //dati della stazione
  final Color headerColor; //colore "primario"
  final Color accentColor; //colore "secondario"

  //costruttore del widget
  const _InfoBenzinaio({
    required this.station,
    required this.headerColor,
    required this.accentColor,
  });

  @override
  State<_InfoBenzinaio> createState() => _InfoBenzinaioState();
}

//stato del widget _GasStationInfoTab
class _InfoBenzinaioState extends State<_InfoBenzinaio> {
  //repository per le chiamate al database
  final BenzinaioRepository _repo = BenzinaioRepository();

  //controller per il campo "Apertura"
  final TextEditingController _aperturaController = TextEditingController();
  //controller per il campo "Chiusura"
  final TextEditingController _chiusuraController = TextEditingController();
  //controller per il campo "Note e Descrizione"
  final TextEditingController _noteController = TextEditingController();

  bool _serviziIgienici = false; //booleano per i servizi igienici
  bool _barRistorazione = false; //booleano per il bar/ristorazione
  bool _editMode = false; //booleano per la modalità di modifica
  bool _isLoading = true; //booleano per il caricamento iniziale dei dati
  bool _isSaving = false; //booleano per il salvataggio in corso
  String?
  _infoId; //id della riga "info_benzinai" esistente (null se non ancora creata)

  //funzione di inizializzazione del widget
  @override
  void initState() {
    super.initState();
    _caricaInfo();
  }

  //funzione di pulizia del widget (libero i controller dalla memoria)
  @override
  void dispose() {
    _aperturaController.dispose();
    _chiusuraController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  //funzione di caricamento delle informazioni aggiuntive del benzinaio
  Future<void> _caricaInfo() async {
    try {
      //carico le informazioni aggiuntive tramite il repository
      final info = await _repo.fetchInfoByBenzinaio(widget.station.idImpianto);
      if (!mounted) return; //se il widget non è più montato, esco subito
      //aggiorno lo stato del widget con le informazioni caricate
      setState(() {
        if (info != null) {
          _infoId = info.id;
          _aperturaController.text = info.orarioApertura ?? '';
          _chiusuraController.text = info.orarioChiusura ?? '';
          _serviziIgienici = info.isBagno ?? false;
          _barRistorazione = info.isBar ?? false;
          _noteController.text = info.descEstesa ?? '';
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  //funzione che gestisce il salvataggio delle modifiche
  Future<void> _onSalvaInfo() async {
    //il salvataggio richiede che l'utente abbia effettuato il login
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Devi effettuare il login.')),
      );
      return;
    }

    final apStr = _aperturaController.text
        .trim(); //prendo il testo del campo "Apertura" e lo pulisco dagli spazi
    final chStr = _chiusuraController.text
        .trim(); //prendo il testo del campo "Chiusura" e lo pulisco dagli spazi

    //gli orari sono obbligatori da inserire
    if (apStr.isEmpty || chStr.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Inserisci orario di apertura e chiusura.'),
        ),
      );
      return;
    }

    //mostro un indicatore di caricamento e chiamo il metodo salvaInfoBenzinaio del repository
    setState(() => _isSaving = true);
    try {
      //creo un oggetto InfoBenzinaio con le informazioni da salvare
      final nuovaInfo = InfoBenzinaio(
        id: _infoId,
        idImpianto: widget.station.idImpianto,
        idUtente: user.id,
        orarioApertura: apStr,
        orarioChiusura: chStr,
        isBar: _barRistorazione,
        isBagno: _serviziIgienici,
        descEstesa: _noteController.text.trim(),
      );

      final salvata = await _repo.salvaInfoBenzinaio(
        nuovaInfo,
      ); //salvo le informazioni tramite il repository
      if (!mounted) return;
      //aggiorno lo stato del widget con le informazioni salvate (se il widget è ancora montato)
      setState(() {
        _infoId = salvata.id;
        _editMode = false;
        _isSaving = false;
      });
      //mostro un messaggio di conferma tramite uno SnackBar
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Informazioni salvate!')));
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Errore nel salvataggio delle informazioni.'),
        ),
      );
    }
  }

  //funzione che gestisce la segnalazione di un'informazione errata,
  //aprendo il client email con un messaggio precompilato
  Future<void> _onSegnala() async {
    final nome = widget.station.bandiera ?? 'Stazione sconosciuta';
    //creo un URI mailto con il destinatario, l'oggetto e il corpo del messaggio precompilati
    final uri = Uri(
      scheme: 'mailto',
      path: 'info@fuelly.com',
      queryParameters: {
        'subject': 'Segnalazione Benzinaio: $nome',
        'body': 'Problemi riscontrati: ',
      },
    );

    //lancio l'URI mailto tramite launchUrl, che aprirà il client email predefinito dell'utente
    final opened = await launchUrl(uri);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossibile aprire il client email.')),
      );
    }
  }

  //WIDGET PER IL BAGNO , GESTORE, ORARI....
  @override
  Widget build(BuildContext context) {

    final gestore = widget.station.gestore; //nome del gestore (se presente)

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0), //padding
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          //NOME DEL GESTORE (se presente)
          //(...[] è un operatore di spread che permette di scompattare una lista di widget all'interno di un'altra lista di widget)
          //in questo caso, lo usiamo per generare blocchi di widget condizionali (se il gestore è presente, allora aggiungi questi quattro widget alla Column. Altrimenti, non aggiungere nulla)
          if (gestore != null && gestore.trim().isNotEmpty) ...[
            Text(
              gestore.toUpperCase(),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                fontFamily: 'Chakra Petch',
              ),
            ),
            const SizedBox(height: 8),
            Container(width: 60, height: 3, color: widget.headerColor),
            const SizedBox(height: 16),
          ],

          // --- CARD ORARI DI SERVIZIO ---
          _InfoCard(
            title: 'Orari di Servizio',
            child: Row(
              children: [
                Expanded(
                  child: _InfoTextField(
                    controller: _aperturaController,
                    label: 'Apertura',
                    enabled: _editMode,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _InfoTextField(
                    controller: _chiusuraController,
                    label: 'Chiusura',
                    enabled: _editMode,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // --- CARD SERVIZI ---
          _InfoCard(
            title: null,
            child: Column(
              children: [
                _InfoSwitchRow(
                  label: 'Servizi Igienici',
                  value: _serviziIgienici,
                  accentColor: widget.accentColor,
                  onChanged: _editMode
                      ? (val) => setState(() => _serviziIgienici = val)
                      : null,
                ),
                const Divider(height: 24),
                _InfoSwitchRow(
                  label: 'Bar / Ristorazione',
                  value: _barRistorazione,
                  accentColor: widget.accentColor,
                  onChanged: _editMode
                      ? (val) => setState(() => _barRistorazione = val)
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // --- CARD NOTE E DESCRIZIONE ---
          _InfoCard(
            title: null,
            child: _InfoTextField(
              controller: _noteController,
              label: 'Note e Descrizione',
              enabled: _editMode,
              maxLines: 4,
            ),
          ),
          const SizedBox(height: 16),

          // --- PULSANTI MODIFICA / SEGNALA / SALVA ---
          Row(
            children: [
              //pulsante MODIFICA
              TextButton.icon(
                onPressed: () => setState(() => _editMode = !_editMode),
                icon: const Icon(Icons.edit, size: 18, color: Colors.black87),
                label: const Text(
                  'MODIFICA',
                  style: TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Chakra Petch',
                  ),
                ),
              ),
              const Spacer(),
              //pulsante SEGNALA
              ElevatedButton.icon(
                onPressed: _onSegnala,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                icon: const Icon(Icons.warning_amber_rounded, size: 18),
                label: const Text(
                  'SEGNALA',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Chakra Petch',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              //pulsante SALVA
              ElevatedButton.icon(

                onPressed: (_editMode && !_isSaving) ? _onSalvaInfo : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.accentColor,
                  foregroundColor: widget.headerColor,
                  disabledBackgroundColor: widget.accentColor.withValues(
                    alpha: 0.4,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                icon: _isSaving
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: widget.headerColor,
                        ),
                      )
                    : const Icon(Icons.save, size: 18),
                label: const Text(
                  'SALVA',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Chakra Petch',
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

//widget privato per una "card" generica usata nel tab INFO (per "raggruppare" i campi in sezioni)
class _InfoCard extends StatelessWidget {
  final String? title; //titolo della card (opzionale)
  final Widget child; //contenuto della card

  //costruttore del widget
  const _InfoCard({required this.title, required this.child});

  //metodo principale di costruzione dell'UI
  //WIDGET DI UNA CARD GENERICA USATA NEL TAB INFO (per "raggruppare" i campi in sezioni)
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        //stile della card
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                fontFamily: 'Chakra Petch',
              ),
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}

//widget privato per un campo di testo del tab INFO
class _InfoTextField extends StatelessWidget {
  final TextEditingController controller; //controller del campo
  final String label; //etichetta del campo
  final bool enabled; //booleano che indica se il campo è modificabile
  final int maxLines; //numero massimo di righe

  //costruttore del widget
  const _InfoTextField({
    required this.controller,
    required this.label,
    required this.enabled,
    this.maxLines = 1,
  });

  //metodo principale di costruzione dell'UI
  //WIDGET DI UN CAMPO DI TESTO USATO NEL TAB INFO
  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      readOnly: !enabled, //se non in modifica, il campo è di sola lettura
      maxLines: maxLines,
      style: const TextStyle(
        fontSize: 16,
        color: Colors.black,
        fontFamily: 'Chakra Petch',
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: Colors.black54,
          fontFamily: 'DMSans',
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.black26),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.black, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
    );
  }
}

//widget privato per una riga "etichetta + switch" del tab INFO (per servizi igienici, bar ect.)
class _InfoSwitchRow extends StatelessWidget {
  final String label; //etichetta dello switch
  final bool value; //valore dello switch
  final Color accentColor; //colore "secondario"
  final ValueChanged<bool>? onChanged; //azione da eseguire al cambio di stato

  //costruttore del widget
  const _InfoSwitchRow({
    required this.label,
    required this.value,
    required this.accentColor,
    required this.onChanged,
  });

  //WIDGET ETICHETTA + SWITCH (BAGNO)
  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 15, fontFamily: 'DMSans')),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: Colors.black,
          activeTrackColor: accentColor,
        ),
      ],
    );
  }
}
