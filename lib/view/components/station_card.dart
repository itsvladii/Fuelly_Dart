import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class StationCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String price;
  final String? secondaryPrice;
  final Color color;
  final Color accentColor;
  final String? logoAsset;

  const StationCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.price,
    this.secondaryPrice,
    required this.color,
    required this.accentColor,
    this.logoAsset,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(24), //raggio degli angoli della card
      elevation: 12, //profondità della card
      color: color, //colore di sfondo della card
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
                    title,
                    style: TextStyle(
                      fontFamily: 'Chakra Petch',
                      color: accentColor,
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
                      subtitle,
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
                          price, //prezzo primario della card
                          overflow: TextOverflow.ellipsis,
                          softWrap: false,
                          style: TextStyle(
                            fontFamily: 'Chakra Petch',
                            color: accentColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          //prezzo secondario della card
                          secondaryPrice ?? '',
                          overflow: TextOverflow.ellipsis,
                          softWrap: false,
                          style: TextStyle(
                            fontFamily: 'Chakra Petch',
                            color: accentColor,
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
            SizedBox(
              width: 100,
              height: 100,
              child:
                  logoAsset!.toLowerCase().endsWith(
                    '.svg',
                  ) //se il logo è SVG, uso SvgPicture altrimenti Image
                  ? SvgPicture.asset(
                      logoAsset!,
                      fit: BoxFit.scaleDown,
                      //costruttore del placeholder durante il caricamento del logo
                      placeholderBuilder: (context) => Container(
                        decoration: BoxDecoration(
                          color: Colors.white10,
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    )
                  : Image.asset(logoAsset!, fit: BoxFit.contain),
            ),
          ],
        ),
      ),
    );
  }
}
