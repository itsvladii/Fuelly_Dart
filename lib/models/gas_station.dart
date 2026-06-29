//classe che rappresenta il prezzo di un singolo carburante per un distributore,
//comprensiva della modalità di servizio (self o servito) e della data di comunicazione
class GasPrice {
  final String descCarburante;
  final double prezzo;
  final bool isSelf;
  final String? dtComu;

  //costruttore della classe (modo standard,per creare un oggetto da zero)
  const GasPrice({
    required this.descCarburante,
    required this.prezzo,
    required this.isSelf,
    this.dtComu,
  });

  //factory per creare un oggetto GasPrice a partire da una mappa di dati (serializzazione)
  factory GasPrice.fromMap(Map<String, dynamic> map) {
    //il campo isSelf arriva dal DB come testo ('1' per self-service, '0' per servito),
    //quindi lo interpreto in modo permissivo per evitare problemi di formato
    final rawIsSelf = map['isSelf']?.toString().trim().toLowerCase();
    final bool isSelf =
        rawIsSelf == '1' || rawIsSelf == 'true' || rawIsSelf == 'si';

    //restituisco un oggetto GasPrice creato a partire dai dati presenti nella mappa
    return GasPrice(
      descCarburante: map['descCarburante'] as String,
      prezzo: (map['prezzo'] as num).toDouble(),
      isSelf: isSelf,
      dtComu: map['dtComu'] as String?,
    );
  }

  //etichetta leggibile per la data dell'ultimo aggiornamento del prezzo (se disponibile e in un formato riconoscibile)
  String? get dataAggiornamentoLabel {
    if (dtComu == null || dtComu!.isEmpty) return null;
    final parsed = DateTime.tryParse(dtComu!);
    //se non riesco a interpretare la data, mostro semplicemente la stringa originale
    if (parsed == null) return 'Aggiornato il $dtComu';
    final gg = parsed.day.toString().padLeft(2, '0');
    final mm = parsed.month.toString().padLeft(2, '0');
    return 'Aggiornato il $gg/$mm/${parsed.year}';
  }
}

//classe che rappresenta il prezzo medio regionale di un determinato carburante,
//usata come riferimento per confrontare il prezzo di un impianto con la media della sua regione
class MediaRegionale {
  final String tipologia;
  final bool isSelf;
  final double prezzoMedio;

  //costruttore della classe (modo standard,per creare un oggetto da zero)
  const MediaRegionale({
    required this.tipologia,
    required this.isSelf,
    required this.prezzoMedio,
  });

  //factory per creare un oggetto MediaRegionale a partire da una mappa di dati (serializzazione)
  factory MediaRegionale.fromMap(Map<String, dynamic> map) {
    //stessa logica permissiva usata per GasPrice, dato che anche qui isSelf arriva come testo
    final rawIsSelf = map['isSelf']?.toString().trim().toLowerCase();
    final bool isSelf =
        rawIsSelf == '1' || rawIsSelf == 'true' || rawIsSelf == 'si';

    //restituisco un oggetto MediaRegionale creato a partire dai dati presenti nella mappa
    return MediaRegionale(
      tipologia: map['tipologia'] as String,
      isSelf: isSelf,
      prezzoMedio: (map['prezzo_medio'] as num).toDouble(),
    );
  }
}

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
