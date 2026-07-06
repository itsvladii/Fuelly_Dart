import 'package:supabase_flutter/supabase_flutter.dart';
import 'benzinaio.dart';

//repository per i distributori di benzina
class BenzinaioRepository {
  final SupabaseClient _client = Supabase
      .instance
      .client; //istanza del client Supabase per le chiamate al database
  static const double _raggioKm =
      10.0; //raggio in km per la ricerca dei distributori vicini

  //funzione per ottenere i distributori di benzina vicini
  Future<List<Benzinaio>> fetchBenzinaiVicini({
    required double lat,
    required double lon,
  }) async {
    //chiamata alla funzione RPC definita in Supabase per ottenere i distributori di benzina vicini
    final response = await _client.rpc(
      'get_benzinai_vicini',
      params: {'user_lat': lat, 'user_lon': lon, 'raggio_km': _raggioKm},
    );

    //converto l'output della funzione RPC in una lista di oggetti
    final List<dynamic> data = response as List<dynamic>;
    //restituisco la lista di oggetti GasStation creati a partire dai dati ottenuti dal database
    return data
        .map((e) => Benzinaio.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  //funzione per ottenere tutti i prezzi (sia self che servito) di un determinato impianto,
  //usata nella schermata di dettaglio per mostrare il prezzo corretto in base al toggle selezionato
  Future<List<PrezzoCarburante>> fetchPrezziByBenzinaio(int idImpianto) async {
    //interrogo direttamente la tabella "prezzi" filtrando per l'id dell'impianto richiesto
    final response = await _client
        .from('prezzi')
        .select()
        .eq('idImpianto', idImpianto);

    final List<dynamic> data = response as List<dynamic>;
    //restituisco la lista di oggetti GasPrice creati a partire dai dati ottenuti dal database
    return data
        .map((e) => PrezzoCarburante.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  //funzione per ottenere le medie regionali dei carburanti associate alla provincia di un impianto.
  //dato che il benzinaio ha solo la provincia, prima risalgo alla regione tramite "province_regioni",
  //poi recupero le medie regionali di quella regione dalla tabella "media_regionale"
  Future<List<MediaRegionale>> fetchMedieRegionaliByProvincia(
    String? provincia,
  ) async {
    if (provincia == null) return [];

    //primo passaggio: dalla provincia del benzinaio ricavo la regione di appartenenza
    final regioneResponse = await _client
        .from('province_regioni')
        .select('regione')
        .eq('provincia', provincia)
        .maybeSingle();

    final String? regione = regioneResponse?['regione'] as String?;
    if (regione == null) return [];

    //secondo passaggio: con la regione ottenuta, recupero le medie regionali dei vari carburanti
    final response = await _client
        .from('media_regionale')
        .select()
        .eq('regione', regione);

    final List<dynamic> mediaData = response as List<dynamic>;
    //restituisco la lista di oggetti MediaRegionale creati a partire dai dati ottenuti dal database
    return mediaData
        .map((e) => MediaRegionale.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  //funzione di fetching delle info aggiuntive di un impianto (orari, bar, bagno, descrizione).
  //se sono presenti più righe per lo stesso impianto, prendiamo l'ultima (la più recente)
  Future<InfoBenzinaio?> fetchInfoByBenzinaio(int idImpianto) async {
    final response = await _client
        .from('info_benzinai')
        .select()
        .eq('idImpianto', idImpianto);

    final List<dynamic> data = response as List<dynamic>;
    if (data.isEmpty) return null;
    return InfoBenzinaio.fromMap(data.last as Map<String, dynamic>);
  }

  //funzione di salvataggio (upsert, quindi update delle info se il benzinaio esiste o insert se non c'erano)
  //delle info aggiuntive di un benzinaio (orari, bar, bagno, descrizione)
  Future<InfoBenzinaio> salvaInfoBenzinaio(InfoBenzinaio info) async {
    final response = await _client
        .from('info_benzinai')
        .upsert(info.toMap())
        .select()
        .single();

    return InfoBenzinaio.fromMap(response);
  }

  //funzione per ottenere i distributori di benzina salvati dall'utente
  Future<List<Benzinaio>> fetchBenzinaiSalvati(String userId) async {
    //chiamata alla funzione RPC definita in Supabase (get_benzinai_salvati) per ottenere i distributori di benzina salvati dall'utente
    final response = await _client.rpc(
      'get_benzinai_salvati',
      params: {'user_id': userId},
    );

    //l'output di supabase è di tipo JSON, che Dart interpreta come tipo generico "dynamic"
    //quindi salvo l'output in una lista di oggetti di tipo dynamic
    final List<dynamic> data = response as List<dynamic>;

    //scorro per ogni elemento della lista e lo converto in un oggetto Benzinaio,
    //usando il metodo fromMap della classe Benzinaio e creo la lista definitiva di oggetti Benzinaio
    //con .toList()
    return data
        .map((e) => Benzinaio.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  //funzione che aggiunge/rimuove un benzinaio dai salvati dell'utente,
  //restituendo true se ora risulta salvato, false se è stato rimosso
  Future<bool> toggleSalvatoBenzinaio(String userId, int idImpianto) async {
    //vado a verificare se il benzinaio è già salvato dall'utente, interrogando la tabella "salvati_benzinai"
    const tabella = 'salvati_benzinai';
    final esistente = await _client
        .from(tabella)
        .select()
        .eq('idUtente', userId)
        .eq('idImpianto', idImpianto);

    //se esiste già, lo rimuovo, altrimenti lo aggiungo
    if ((esistente as List).isNotEmpty) {
      await _client
          .from(tabella)
          .delete()
          .eq('idUtente', userId)
          .eq('idImpianto', idImpianto);
      return false; //ora non è più salvato
    } else {
      await _client.from(tabella).insert({
        'idUtente': userId,
        'idImpianto': idImpianto,
      });
      return true; //ora è salvato
    }
  }

  //funzione che verifica se un benzinaio è già salvato dall'utente
  Future<bool> verificaSalvatoBenzinaio(String userId, int idImpianto) async {
    //interrogo la tabella "salvati_benzinai" per verificare se esiste una riga con l'id dell'utente e l'id dell'impianto
    final response = await _client
        .from('salvati_benzinai')
        .select()
        .eq('idUtente', userId)
        .eq('idImpianto', idImpianto);
    //restituisco true se esiste almeno una riga, false altrimenti
    return (response as List).isNotEmpty;
  }

  Future<List<Benzinaio>> fetchTopSalvatiBenzinai() async {
    //chiamiamo la funzione RPC
    final response = await _client.rpc('get_benzinai_piu_salvati_full');
    final List<dynamic> data = response as List<dynamic>;

    //mappatura dei risultati della query in una lista di Benzinai
    return data
        .map((e) => Benzinaio.fromMap(e as Map<String, dynamic>))
        .toList();
  }
}
