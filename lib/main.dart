import 'package:flutter/material.dart';
import 'core/supabase_config.dart';
import 'activity/maps_activity.dart';

//funzione di ingresso dell'applicazione
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  //inizializza Supabase tramite la classe esterna su database.dart
  await SupabaseConfig.initialize();

  //avvia l'applicazione
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: MyApp()));
}

//classe della "activity", che ora estende StatefulWidget per gestire il timer
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    // Imposta un timer di 3 secondi prima di passare alla mappa
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MapsActivity()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
      backgroundColor: const Color.fromRGBO(
        11,
        61,
        46,
        1,
      ), //colore di sfondo della schermata
    );
  }
}
