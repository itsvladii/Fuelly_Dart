//modello per le colonnine di ricarica delle macchine elettriche

//classe che rappresenta un connettore di ricarica per auto elettriche
class ConnettoreEV {
  final String? tipo;
  final double? potenzaKw;
  final String? corrente;
  final String? stato;
  final int? quantita;

  //costruttore della classe (modo standard,per creare un oggetto da zero)
  const ConnettoreEV({
    this.tipo,
    this.potenzaKw,
    this.corrente,
    this.stato,
    this.quantita,
  });

  //factory per creare un oggetto EvConnector a partire da una mappa di dati (serializzazione)
  factory ConnettoreEV.fromMap(Map<String, dynamic> map) {
    //restituisco un oggetto EvConnector creato a partire dai dati presenti nella mappa
    return ConnettoreEV(
      tipo: map['tipo'] as String?,
      potenzaKw: map['potenza'] != null
          ? (map['potenza'] as num).toDouble()
          : null,
      corrente: map['corrente'] as String?,
      stato: map['stato'] as String?,
      quantita: map['quantita'] as int?,
    );
  }

  //metodo per ottenere l'icona relativa al tipo di connettore
  String get iconAsset {
    final name = tipo?.toLowerCase().trim() ?? '';
    if (name.contains('ccs') &&
        (name.contains('combo 2') || name.contains('type 2'))) {
      return 'assets/icons/ev/ic_type2.svg';
    }
    if (name.contains('chademo')) {
      return 'assets/icons/ev/ic_chademo.svg';
    }

    return 'assets/logos/ev/generic_logo_ev.svg'; // Icona generica (fulmine)
  }
}

//classe che rappresenta una stazione di ricarica per auto elettriche
class ColonninaEV {
  final int ocmId;
  final String? nome;
  final String? indirizzo;
  final String? comune;
  final String? provincia;
  final double latitudine;
  final double longitudine;
  final String? operatoreNome;
  final int? numPunti;
  final String? stato;
  final List<ConnettoreEV> connettori;

  //costruttore della classe (modo standard,per creare un oggetto da zero)
  const ColonninaEV({
    required this.ocmId,
    this.nome,
    this.indirizzo,
    this.comune,
    this.provincia,
    required this.latitudine,
    required this.longitudine,
    this.operatoreNome,
    this.numPunti,
    this.stato,
    this.connettori = const [],
  });

  //factory per creare un oggetto EvStation a partire da una mappa di dati (serializzazione)
  factory ColonninaEV.fromMap(Map<String, dynamic> map) {
    final rawConnettori =
        map['connettori']; //estraggo i dati dei connettori dalla mappa
    //creo una lista di oggetti EvConnector a partire dai dati dei connettori presenti nella mappa, se ci sono
    final List<ConnettoreEV> connettoriList = rawConnettori != null
        ? (rawConnettori as List<dynamic>)
              .map((c) => ConnettoreEV.fromMap(c as Map<String, dynamic>))
              .toList()
        : [];

    //restituisco un oggetto EvStation creato a partire dai dati presenti nella mappa
    return ColonninaEV(
      ocmId: map['ocm_id'] as int,
      nome: map['nome'] as String?,
      indirizzo: map['indirizzo'] as String?,
      comune: map['comune'] as String?,
      provincia: map['provincia'] as String?,
      latitudine: (map['latitudine'] as num).toDouble(),
      longitudine: (map['longitudine'] as num).toDouble(),
      operatoreNome: map['operatore_nome'] as String?,
      numPunti: map['num_punti'] as int?,
      stato: map['stato'] as String?,
      connettori: connettoriList,
    );
  }

  //metodo per ottenere la potenza massima tra i connettori disponibili nella stazione
  double? get maxPotenzaKw {
    //se non ci sono connettori, restituisco null
    if (connettori.isEmpty) {
      return null;
    }
    //creo una lista delle potenze dei connettori che hanno una potenza definita
    final powers = connettori
        .where((c) => c.potenzaKw != null)
        .map((c) => c.potenzaKw!);
    return powers.isEmpty ? null : powers.reduce((a, b) => a > b ? a : b);
  }

  //metodo per ottenere il logo relativo al operatore della stazione di ricarica
  String? get logoAsset {
    final name = operatoreNome
        ?.toLowerCase(); //nome dell'operatore in minuscolo
    if (name == null) return null; //se il nome è nullo, restituisco null
    if (name.contains('enel')) return 'assets/logos/ev/logo_enelx.png';
    if (name.contains('tesla')) return 'assets/logos/ev/logo_tesla.png';
    return 'assets/logos/ev/generic_logo_ev.svg'; //se non ho l'asset, mostro un asset generico
  }
}
