import 'package:flutter/material.dart';
import 'package:vector_graphics/vector_graphics.dart';

//==========================================
// CARD CHE MOSTRA LE INFORMAZIONI DI UNA STAZIONE (BENZINAIO O COLONNINA EV)
//==========================================

class CardStazione extends StatelessWidget {
  final String titolo; //nome dell'impianto
  final String indirizzo; //indirizzo dell'impianto
  final String
  prezzoPrimario; //prezzo primario della card (benzina per benzinai o num. punti di ricarcia per colonnine EV)
  final String?
  prezzoSecondario; //prezzo secondario della card (diesel per benzinai, per colonnine EV non viene usato)
  final Color colorePrimario; //colore di sfondo della card
  final Color coloreSecondario; //colore del testo della card
  final String?
  logoAsset; //logo dell'impianto (può essere null se non disponibile)

  //costruttore del widget
  const CardStazione({
    super.key,
    required this.titolo,
    required this.indirizzo,
    required this.prezzoPrimario,
    this.prezzoSecondario,
    required this.colorePrimario,
    required this.coloreSecondario,
    this.logoAsset,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(24), //raggio degli angoli della card
      elevation: 12, //profondità della card
      color: colorePrimario, //colore di sfondo della card
      child: Container(
        width: double
            .infinity, //larghezza della card (infinity indica la larghezza massima consentita dal widget padre)
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 20,
        ), //padding della card (simmetrico in verticale e orizzontale)
        child: Row(
          crossAxisAlignment: CrossAxisAlignment
              .start, //allineamento verticale dei figli (start indica che parte da sinistra verso destra)
          children: [
            Expanded(
              //widget che occupa tutto lo spazio rimanente lungo l'asse orrizontale
              child: Column(
                mainAxisSize: MainAxisSize
                    .min, //altezza massima della colonna (min indica che sarà tanto alto quanto la somma delle altezze dei suoi figli)
                crossAxisAlignment: CrossAxisAlignment
                    .start, //allineamento orrizontale dei figli
                children: [
                  Text(
                    //titolo della card
                    titolo,
                    style: TextStyle(
                      fontFamily: 'Chakra Petch',
                      color: coloreSecondario,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(
                    height: 8,
                  ), //spazio tra il titolo e il sottotitolo
                  //box con vincoli di dimensione (per eventuali indirizzi chilometrici)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 60),
                    child: Text(
                      //sottotitolo della card
                      indirizzo,
                      maxLines: 3,
                      overflow: TextOverflow.clip,
                      style: const TextStyle(
                        fontFamily: 'Chakra Petch',
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(
                    height: 16,
                  ), //spazio tra il sottotitolo e i prezzi
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          prezzoPrimario, //prezzo primario della card
                          overflow: TextOverflow.ellipsis,
                          softWrap: false,
                          style: TextStyle(
                            fontFamily: 'Chakra Petch',
                            color: coloreSecondario,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          //prezzo secondario della card
                          prezzoSecondario ?? '',
                          overflow: TextOverflow.ellipsis,
                          softWrap: false,
                          style: TextStyle(
                            fontFamily: 'Chakra Petch',
                            color: coloreSecondario,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16), //spazio tra il titolo e il logo
            SizedBox(width: 100, height: 100, child: _buildLogo()),
          ],
        ),
      ),
    );
  }

  /// Metodo privato per costruire il widget del logo della stazione.
  Widget _buildLogo() {
    final asset = logoAsset;
    if (asset == null) {
      //se non c'è un logo, non mostro nulla (non dovrebbe succedere visto che c'è un placeholder come fallback nei model)
      return const SizedBox.shrink();
    }

    if (asset.toLowerCase().endsWith('.svg')) {
      //se è un SVG, usa VectorGraphic (dal package vector_graphics)
      //sostituisce .svg con .vec per usare l'asset compilato tramite AssetBytesLoader
      return VectorGraphic(
        loader: AssetBytesLoader(asset.replaceAll('.svg', '.vec')),
        fit: BoxFit.scaleDown,
      );
    } else {
      //è un PNG o altro formato immagine (uso Image.asset)
      return Image.asset(asset, fit: BoxFit.contain);
    }
  }
}
