//modello per i distributori di benzina
class GasStation {
  final int idImpianto;
  final String? gestore;
  final String? bandiera;
  final String? indirizzo;
  final String? comune;
  final String? provincia;
  final double latitudine;
  final double longitudine;
  final double? prezzoBenzina;
  final double? prezzoDiesel;
  final double? prezzoMetano;
  final double? prezzoGpl;

  //costruttore della classe (modo standard,per creare un oggetto da zero)
  const GasStation({
    required this.idImpianto,
    this.gestore,
    this.bandiera,
    this.indirizzo,
    this.comune,
    this.provincia,
    required this.latitudine,
    required this.longitudine,
    this.prezzoBenzina,
    this.prezzoDiesel,
    this.prezzoMetano,
    this.prezzoGpl,
  });

  //factory per creare un oggetto GasStation a partire da una mappa di dati (serializzazione)
  factory GasStation.fromMap(Map<String, dynamic> map) {
    //restituisco un oggetto GasStation creato a partire dai dati presenti nella mappa
    return GasStation(
      idImpianto: map['idImpianto'] as int,
      gestore: map['Gestore'] as String?,
      bandiera: map['Bandiera'] as String?,
      indirizzo: map['Indirizzo'] as String?,
      comune: map['Comune'] as String?,
      provincia: map['Provincia'] as String?,
      latitudine: (map['Latitudine'] as num).toDouble(),
      longitudine: (map['Longitudine'] as num).toDouble(),
      prezzoBenzina: map['prezzo_benzina'] != null
          ? (map['prezzo_benzina'] as num).toDouble()
          : null,
      prezzoDiesel: map['prezzo_diesel'] != null
          ? (map['prezzo_diesel'] as num).toDouble()
          : null,
      prezzoMetano: map['prezzo_metano'] != null
          ? (map['prezzo_metano'] as num).toDouble()
          : null,
      prezzoGpl: map['prezzo_gpl'] != null
          ? (map['prezzo_gpl'] as num).toDouble()
          : null,
    );
  }

  //metodo per ottenere il prezzo migliore disponibile tra benzina, diesel, metano e gpl
  String get bestPriceLabel {
    if (prezzoBenzina != null) {
      return '🟢 Benzina: €${prezzoBenzina!.toStringAsFixed(3)}';
    }
    if (prezzoDiesel != null) {
      return '🟠 Diesel: €${prezzoDiesel!.toStringAsFixed(3)}';
    }
    if (prezzoMetano != null) {
      return '🔵 Metano: €${prezzoMetano!.toStringAsFixed(3)}';
    }
    if (prezzoGpl != null) {
      return '🟣 GPL: €${prezzoGpl!.toStringAsFixed(3)}';
    }
    return 'Prezzi non disponibili';
  }

  //metodo per ottenere il logo relativo alla bandiera del benzinaio
  String? get logoAsset {
    final name = bandiera?.toLowerCase(); //nome della bandiera in minuscolo
    if (name == null) return null;
    if (name.contains('q8')) return 'assets/logos/gas/logo_q8.png';
    if (name.contains('esso')) return 'assets/logos/gas/logo_esso.svg';
    if (name.contains('agip')) return 'assets/logos/gas/logo_agipeni.svg';
    if (name.contains('ip')) return 'assets/logos/gas/logo_ip.png';
    if (name.contains('shell')) return 'assets/logos/gas/logo_shell.svg';
    if (name.contains('tamoil')) return 'assets/logos/gas/logo_tamoil.svg';
    if (name.contains('beyfin')) return 'assets/logos/gas/logo_beyfin.svg';
    if (name.contains('retitalia')) {
      return 'assets/logos/gas/logo_retitalia.png';
    }
    return 'assets/logos/gas/generic_logo_fuel.svg'; //se non ho l'asset, mostro un asset generico
  }
}
