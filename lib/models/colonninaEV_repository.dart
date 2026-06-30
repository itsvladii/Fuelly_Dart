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
    //restituisco la lista di oggetti EvStation creati a partire dai dati ottenuti dal database
    return data
        .map((e) => ColonninaEV.fromMap(e as Map<String, dynamic>))
        .toList();
  }
}
