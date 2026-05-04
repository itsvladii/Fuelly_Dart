import 'package:flutter/material.dart';

//funzione di ingresso dell'applicazione
void main() {
  runApp(const MyApp());
}

//classe della "activity", che estende StatelessWidget (cioè un widget che non ha stato, non cambia dinamicamente)
class MyApp extends StatelessWidget {
  //costruttore della classe (non necessario sempre, ma utile)
  const MyApp({super.key});

  //metodo principale della classe "build", che costruisce l'interfaccia utente
  // (qui imposti l'UI dell'activity)
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      //rimuove il banner di debug in alto a destra
      debugShowCheckedModeBanner: false,
      //definisco la schermata
      home: Scaffold(
        //definisco il corpo della schermata, con al suo interno un widget "Center" che centra il suo contenuto
        body: Center(
          //dentro il body, definisco un widget "Text" che mostra il testo "FUELLY" con uno stile personalizzato
          child: Text(
            'FUELLY', //testo da visualizzare
            //stile del testo, con colore, dimensione, peso, font e stile
            style: TextStyle(
              color: Color.fromRGBO(223, 255, 0, 1),
              fontSize: 75,
              fontWeight: FontWeight.bold,
              fontFamily: 'Chakra Petch',
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
        backgroundColor: Color.fromRGBO(
          11,
          61,
          46,
          1,
        ), //colore di sfondo della schermata
      ),
    );
  }
}
