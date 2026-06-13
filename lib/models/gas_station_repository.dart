import 'package:supabase_flutter/supabase_flutter.dart';
import 'gas_station.dart';

//repository per i distributori di benzina
class GasStationRepository {
  final SupabaseClient _client = Supabase
      .instance
      .client; //istanza del client Supabase per le chiamate al database
  static const double _raggioKm =
      10.0; //raggio in km per la ricerca dei distributori vicini

  //funzione per ottenere i distributori di benzina vicini
  Future<List<GasStation>> fetchGasStationsNearby({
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
        .map((e) => GasStation.fromMap(e as Map<String, dynamic>))
        .toList();
  }
}
