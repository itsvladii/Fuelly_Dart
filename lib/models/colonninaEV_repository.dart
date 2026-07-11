import 'package:supabase_flutter/supabase_flutter.dart';
import 'colonninaEV.dart';

//repository per le colonnine di ricarica delle macchine elettriche
class ColonninaEVRepository {
  final SupabaseClient _client = Supabase
      .instance
      .client; //istanza del client Supabase per le chiamate al database
  static const double _raggioKm =
      10.0; //raggio in km per la ricerca delle colonnine vicine

  //funzione per ottenere le colonnine di ricarica vicine
  Future<List<ColonninaEV>> fetchColonnineVicine({
    required double lat,
    required double lon,
  }) async {
    //chiamata alla funzione RPC definita in Supabase per ottenere le colonnine di ricarica vicine
    final response = await _client.rpc(
      'get_colonnine_vicine',
      params: {'user_lat': lat, 'user_lon': lon, 'raggio_km': _raggioKm},
    );

    //converto l'output della funzione RPC in una lista di oggetti
    final List<dynamic> data = response as List<dynamic>;
    //restituisco la lista di oggetti ColonninaEV creati a partire dai dati ottenuti dal database
    return data
        .map((e) => ColonninaEV.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  //funzione per ottenere le colonnine di ricarica salvate dall'utente
  Future<List<ColonninaEV>> fetchColonnineSalvate(String userId) async {
    //chiamata alla funzione RPC definita in Supabase (get_colonnine_salvati) per ottenere le colonnine di ricarica salvate dall'utente
    final response = await _client.rpc(
      'get_colonnine_salvati',
      params: {'user_id': userId},
    );

    //l'output di supabase è di tipo JSON, che Dart interpreta come tipo generico "dynamic"
    //quindi salvo l'output in una lista di oggetti di tipo dynamic generici
    final List<dynamic> data = response as List<dynamic>;
    //scorro per ogni elemento della lista e lo converto in un oggetto ColonninaEV,
    //usando il metodo fromMap della classe ColonninaEV e creo la lista definitiva di oggetti ColonninaEV
    //con .toList()
    return data
        .map((e) => ColonninaEV.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  //funzione che aggiunge/rimuove una colonnina dai salvati dell'utente,
  //restituendo true se ora risulta salvata, false se è stata rimossa
  Future<bool> toggleSalvatoColonnina(String userId, int ocmId) async {
    const tabella = 'salvati_ev';
    final esistente = await _client
        .from(tabella)
        .select()
        .eq('idUtente', userId)
        .eq('idImpianto', ocmId);

    if ((esistente as List).isNotEmpty) {
      await _client
          .from(tabella)
          .delete()
          .eq('idUtente', userId)
          .eq('idImpianto', ocmId);
      return false; //ora non è più salvata
    } else {
      await _client.from(tabella).insert({
        'idUtente': userId,
        'idImpianto': ocmId,
      });
      return true; //ora è salvata
    }
  }

  //funzione che verifica se una colonnina è già salvata dall'utente
  Future<bool> verificaSalvatoColonnina(String userId, int ocmId) async {
    final response = await _client
        .from('salvati_ev')
        .select()
        .eq('idUtente', userId)
        .eq('idImpianto', ocmId);
    //restituisco true se esiste almeno una riga, false altrimenti
    return (response as List).isNotEmpty;
  }

  //funzione che restituisce le colonnine di ricarica più salvate
  Future<List<ColonninaEV>> fetchTopSalvatiColonnine() async {
    //chiamiamo la funzione RPC (versione piu "completa" della sua controparte Kotlin)
    final response = await _client.rpc('get_colonnine_piu_salvate_full');
    final List<dynamic> data = response as List<dynamic>;

    //mappo i risultati in una lista di ColonnineEV
    return data
        .map((e) => ColonninaEV.fromMap(e as Map<String, dynamic>))
        .toList();
  }
}
