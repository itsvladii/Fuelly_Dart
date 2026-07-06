import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:vector_graphics/vector_graphics.dart';
import '../../models/colonninaEV.dart';
import '../components/dettagli_stazioni.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/colonninaEV_repository.dart';

// ==========================================
// WIDGET DETTAGLI PER COLONNINE ELETTRICHE
// ==========================================

//classe che definisce lo stato del connettore EV (testo e colore)
class _StatoConnettoreEV {
  final String text;
  final Color color;

  //costruttore del widget
  const _StatoConnettoreEV(this.text, this.color);
}

//metodo per la gestione UI dello stato del connettore EV
_StatoConnettoreEV _getStatusInfo(String? rawStatus) {
  final status = rawStatus?.toLowerCase().trim() ?? 'unknown';

  // STATO OPERATIVO
  if (status == 'operational' || status == 'available') {
    return const _StatoConnettoreEV('OPERATIVA', Color(0xFF2E7D32));
  }

  // STATI DI ATTESA O PARZIALI
  if (status.contains('planned')) {
    return const _StatoConnettoreEV('IN ARRIVO', Color(0xFFFBC02D));
  }
  if (status.contains('partly') || status.contains('unknown')) {
    return const _StatoConnettoreEV('STATO IGNOTO', Color(0xFFFBC02D));
  }

  // TEMPORANEAMENTE NON DISPONIBILE
  if (status.contains('temporarily')) {
    return const _StatoConnettoreEV('TEMP. NON DISPONIBILE', Color(0xFFF57C00));
  }

  // NON OPERATIVO O RIMOSSO (default)
  return const _StatoConnettoreEV('NON OPERATIVA', Colors.red);
}

/// Costruisce il testo da condividere per una colonnina di ricarica.
String _shareTextBuilderEV(ColonninaEV station) {
  final sb = StringBuffer();
  final stationName = station.nome ?? station.operatoreNome ?? 'Colonnina EV';
  sb.writeln('⚡ *$stationName*');
  sb.writeln('📍 ${station.indirizzo ?? ''}, ${station.comune ?? ''}\n');

  if (station.numPunti != null && station.numPunti! > 0) {
    sb.writeln('🔌 ${station.numPunti} prese disponibili');
  }
  if (station.maxPotenzaKw != null) {
    sb.writeln(
      '⚡ Potenza massima: ${station.maxPotenzaKw!.toStringAsFixed(1)} kW',
    );
  }
  if (station.stato != null) {
    sb.writeln('ℹ️ Stato: ${station.stato}');
  }

  sb.writeln('\nGuarda su Google Maps:');
  sb.write(
    'https://www.google.com/maps/search/?api=1&query=${station.latitudine},${station.longitudine}',
  );

  return sb.toString();
}

//widget principale per la schermata di dettaglio di una colonnina EV
class DettagliColonninaEV extends StatefulWidget {
  final ColonninaEV station; //dati della colonnina EV
  final LatLng userLocation; //localizzazione dell'utente

  //colori per l'header
  static const Color headerColor = Color(0xFF0B101E);
  static const Color accentColor = Color(0xFF00FFCC);

  //costruttore del widget
  const DettagliColonninaEV({
    super.key,
    required this.station,
    required this.userLocation,
  });

  @override
  State<DettagliColonninaEV> createState() => _DettagliColonninaEVState();
}

class _DettagliColonninaEVState extends State<DettagliColonninaEV> {
  final ColonninaEVRepository _repo = ColonninaEVRepository();

  bool _isSaved = false; //true se la colonnina è già nei salvati dell'utente
  bool _isTogglingBookmark = false; //true mentre la chiamata al DB è in corso

  //funzione di inizializzazione (controlla subito se la colonnina è già salvata)
  @override
  void initState() {
    super.initState();
    _verificaSalvatoEV();
  }

  //controlla se la colonnina è già salvata dall'utente corrente
  Future<void> _verificaSalvatoEV() async {
    final user =
        Supabase.instance.client.auth.currentUser; //ottengo l'utente corrente
    if (user == null) {
      return;
    } //se non c'è utente loggato, non faccio nulla (fallback, non dovrebbe mai succedere)
    try {
      //verifico se la colonnina è già salvata dall'utente, tramite il repository delle colonnine EV
      final saved = await _repo.verificaSalvatoColonnina(
        user.id,
        widget.station.ocmId,
      );
      //se il widget è ancora montato, aggiorno lo stato
      if (mounted) setState(() => _isSaved = saved);
    } catch (_) {}
  }

  //aggiunge o rimuove la colonnina dai salvati
  Future<void> _salvaColonninaEV() async {
    final user =
        Supabase.instance.client.auth.currentUser; //ottengo l'utente corrente
    //se l'utente non è loggato, mostro un messaggio di errore (fallback per sicurezza, in teoria l'utente deve essere loggato per arrivare a questa schermata)
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Devi effettuare il login per salvare.')),
      );
      return;
    }
    setState(() => _isTogglingBookmark = true);
    try {
      //chiamo il repository per aggiungere o rimuovere la colonnina dai salvati dell'utente
      final nowSaved = await _repo.toggleSalvatoColonnina(
        user.id,
        widget.station.ocmId,
      );
      if (!mounted) return;
      //se il widget è ancora montato, aggiorno lo stato e mostro un messaggio di conferma
      setState(() => _isSaved = nowSaved);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nowSaved ? 'Aggiunto ai salvati.' : 'Rimosso dai salvati.',
          ),
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Errore. Riprova.')));
      }
    } finally {
      if (mounted) setState(() => _isTogglingBookmark = false);
    }
  }

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    //calcolo della distanza della colonnina dalla posizione dell'utente
    final double distanceMeters = Geolocator.distanceBetween(
      widget.userLocation.latitude,
      widget.userLocation.longitude,
      widget.station.latitudine,
      widget.station.longitudine,
    );

    //formattazione del titolo della schermata (nome e operatore)
    String title;
    final nome = widget.station.nome;
    final operatore = widget.station.operatoreNome;
    if (nome != null && operatore != null) {
      title = '$nome | $operatore';
    } else {
      title = nome ?? operatore ?? 'Colonnina EV';
    }

    //tutto il widget è contenuto in un DefaultTabController per gestire le tab
    return DefaultTabController(
      length: 1, //numero di tab
      child: Scaffold(
        backgroundColor: Colors.white, //colore dello sfondo
        //APP BAR (pulsante indietro, salvataggio, condivisione ect.)
        appBar: AppBar(
          backgroundColor: DettagliColonninaEV.headerColor,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.share, color: Colors.white),
              onPressed: () => SharePlus.instance.share(
                ShareParams(text: _shareTextBuilderEV(widget.station)),
              ),
            ),
            _isTogglingBookmark
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                  )
                : IconButton(
                    icon: Icon(
                      _isSaved ? Icons.bookmark : Icons.bookmark_border,
                      color: _isSaved
                          ? DettagliColonninaEV.accentColor
                          : Colors.white,
                    ),
                    onPressed: _salvaColonninaEV,
                  ),
          ],
        ),
        //CORPO PRINCIPALE (lista di connettori, recensioni ect.)
        body: Column(
          children: [
            // --- HEADER ---
            HeaderDettagliStazione(
              title: title,
              address: widget.station.indirizzo ?? '',
              city: widget.station.comune ?? '',
              distanceLabel: formattaDistanza(distanceMeters),
              logoAsset: widget.station.logoAsset,
              headerColor: DettagliColonninaEV.headerColor,
              accentColor: DettagliColonninaEV.accentColor,
            ),

            // --- TAB BAR ---
            Container(
              color: DettagliColonninaEV.headerColor,
              child: TabBar(
                indicatorColor: DettagliColonninaEV.accentColor,
                indicatorWeight: 3,
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: DettagliColonninaEV.accentColor,
                unselectedLabelColor: Colors.white54,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  fontFamily: 'Chakra Petch',
                  fontStyle: FontStyle.italic,
                ),
                tabs: const [Tab(text: 'RICARICA')],
              ),
            ),

            // --- TAB VIEWS ---
            Expanded(
              child: TabBarView(
                children: [_ListaConnettoriEV(colonnina: widget.station)],
              ),
            ),
          ],
        ),
        //PULSANTE "OTTIVI INDICAZIONI" (contenuto in una bottom navigation bar)
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: BottoneOttieniIndicazioni(
                //pulsante "Ottieni indicazioni"
                onPressed: () => apriDirezioniGoogleMaps(
                  context,
                  widget.station.latitudine,
                  widget.station.longitudine,
                ),
                backgroundColor: DettagliColonninaEV.accentColor,
                foregroundColor: Colors.black,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

//widget privato per la lista di connettori della colonnina
class _ListaConnettoriEV extends StatelessWidget {
  final ColonninaEV colonnina; //dati della colonnina EV

  //costruttore del widget
  const _ListaConnettoriEV({required this.colonnina});

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    //se non ci sono conettori, mostro un messaggio
    if (colonnina.connettori.isEmpty) {
      return const Center(child: Text('Nessun connettore disponibile'));
    }

    //tutto il widget è contenuto in un SingleChildScrollView per gestire lo scroll della lista
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0), //padding
      child: Column(
        crossAxisAlignment: CrossAxisAlignment
            .start, //allignemento dei figli rispetto all'asse x di Column
        children: [
          const Text(
            //titoletto
            'INFO RICARICA',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              fontFamily: 'Chakra Petch',
            ),
          ),
          const SizedBox(height: 16),
          //prendiamo la lista di connettori e, per ciascuno di essi, crea un widget tramite la funzione _buildConnectorCard
          //(genera un Iterable<Widget> e grazie a ..., scompatta ogni elemento dell'iterable e lo aggiunge alla lista di figli della Column)
          ...colonnina.connettori.map((c) => _buildConnectorCard(c)),
        ],
      ),
    );
  }

  //metodo Widget privato per costruzione della card di un singolo connettore
  Widget _buildConnectorCard(ConnettoreEV connector) {
    final statusInfo = _getStatusInfo(connector.stato);

    return Container(
      margin: const EdgeInsets.only(bottom: 12), //margine inferiore
      padding: const EdgeInsets.all(16), //padding
      decoration: BoxDecoration(
        //stile della card
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment
            .center, //allignemento dei figli rispetto all'asse y di Row
        children: [
          VectorGraphic(
            loader: AssetBytesLoader(
              connector.iconAsset.replaceAll('.svg', '.vec'),
            ),
            width: 30,
            height: 30,
            colorFilter: const ColorFilter.mode(
              Color(0xFF0B101E),
              BlendMode.srcIn,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment
                  .start, //allignemento dei figli rispetto all'asse x di Column
              children: [
                //nome del connettore
                Text(
                  connector.tipo ?? 'Connettore Sconosciuto',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                    fontFamily: 'Chakra Petch',
                  ),
                ),
                const SizedBox(height: 4),
                //potenza del connettore e quantità
                Text(
                  '${connector.potenzaKw != null ? '${connector.potenzaKw} kW • ' : ''}x${connector.quantita ?? 1}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.black54,
                    fontFamily: 'DMSans',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              //stato del connettore
              children: [
                Icon(Icons.circle, color: statusInfo.color, size: 10),
                const SizedBox(height: 4),
                Text(
                  statusInfo.text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: statusInfo.color,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                    fontFamily: 'Chakra Petch',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
