import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

// ==========================================
// METODI PRIVATI DI UTILITA'
// ==========================================

/// Metodo che formatta la distanza in metri (se sotto al chilometro) o chilometri.
String formatDistance(double meters) {
  if (meters < 1000) {
    //arrotondo la distanza
    return '${meters.round()} m';
  }
  //divido i metri per 1000 per ottenere i chilometri
  final km = meters / 1000;
  return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
}

/// Metodo che gestisce l'apertura di Google Maps con le indicazioni per le coordinate date.
Future<void> openGoogleMapsDirections(
  BuildContext context,
  double lat,
  double lon,
) async {
  //url di Maps
  final uri = Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=$lat,$lon',
  );
  bool opened = false; //booleano che indica che l'url è stato lanciato o meno
  try {
    opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    ); //apro l'url di maps
  } catch (_) {
    opened = false;
  }
  if (!opened && context.mounted) {
    //se non riesco ad aprire l'URL, mando un messaggio di errore
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Impossibile aprire Google Maps.')),
    );
  }
}

// ==========================================
// WIDGET CHE FUNGE DA "BASE" PER DETTAGLI_ACTIVITY
// ==========================================

/// Widget per l'header della schermata di dettaglio.
class HeaderDettagliStazione extends StatelessWidget {
  final String title; //nome dell'impianto
  final String address; //indirizzo dell'impianto
  final String city; //citta dell'impianto
  final String distanceLabel; //distanza dall'utente
  final String? logoAsset; //logo dell'impianto
  final Color headerColor; //colore dell'header
  final Color accentColor; //colore "secondario"

  //costruttore del widget
  const HeaderDettagliStazione({
    super.key,
    required this.title,
    required this.address,
    required this.city,
    required this.distanceLabel,
    this.logoAsset,
    required this.headerColor,
    required this.accentColor,
  });

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    return Container(
      //contenitore principale
      color: headerColor, //colore dell'header
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0), //padding
        child: Row(
          mainAxisAlignment: MainAxisAlignment
              .spaceBetween, //allignemento dei figli rispetto all'asse x di Row
          crossAxisAlignment: CrossAxisAlignment
              .start, //allignemento dei figli rispetto all'asse y di Row
          children: [
            Expanded(
              //contenitore che occupa lo spazio rimanente di Row
              child: Column(
                crossAxisAlignment: CrossAxisAlignment
                    .start, //allignemento dei figli rispetto all'asse x di Column
                children: [
                  //TITOLO
                  Text(
                    title,
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Chakra Petch',
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 8),
                  //INDIRIZZO
                  Text(
                    '${city.toUpperCase()}\n$address',
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 16,
                      fontFamily: 'Roboto',
                    ),
                  ),
                  const SizedBox(height: 12),
                  //DISTANZA
                  Text(
                    distanceLabel,
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Chakra Petch',
                    ),
                  ),
                ],
              ),
            ),
            //LOGO
            if (logoAsset != null)
              Container(
                //contenitore per il logo
                width: 90,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.centerRight,
                child:
                    logoAsset!.endsWith(
                      '.svg',
                    ) //se il logo è un file svg, usiamo SvgPicture, altrimenti usiamo Image
                    ? SvgPicture.asset(
                        logoAsset!,
                        fit: BoxFit.contain,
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

/// Widget per il pulsante "Ottieni indicazioni" in basso.
class BottoneOttieniIndicazioni extends StatelessWidget {
  final VoidCallback onPressed;
  final Color backgroundColor; //colore del pulsante
  final Color foregroundColor; //colore del testo

  //costruttore del widget
  const BottoneOttieniIndicazioni({
    super.key,
    required this.onPressed,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      //pulsante
      onPressed: onPressed, //azione da eseguire al click
      style: ElevatedButton.styleFrom(
        //stile del pulsante
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 0,
      ),
      child: const Text(
        //testo del pulsante
        'Ottieni indicazioni',
        style: TextStyle(fontSize: 16, fontFamily: 'DMSans'),
      ),
    );
  }
}
