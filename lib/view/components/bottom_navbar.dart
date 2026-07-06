import 'package:flutter/material.dart';

//enum che rappresenta le 4 sezioni disponibili nella bottom navigation bar
enum SezioniNavbar { mappa, salvati, cerca, profilo }

//widget che rappresenta la bottom navigation bar (statelesswidget quindi non mantiene alcun stato interno)
class BottomNavBar extends StatelessWidget {
  final SezioniNavbar
  selected; //sezione attualmente selezionata (evidenziata in giallo-verde)
  final ValueChanged<SezioniNavbar>
  onSectionSelected; //callback richiamata al tap di una sezione

  //costruttore della classe
  const BottomNavBar({
    super.key,
    required this.selected,
    required this.onSectionSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      //container principale
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 10,
      ), //padding simmetrico
      decoration: BoxDecoration(
        color: const Color(0xFF092E23), //sfondo della navbar
        borderRadius: BorderRadius.circular(
          40, //raggio degli angoli della navbar
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment
            .spaceBetween, //allineamento orizzontale dei figli di Row
        children: [
          Expanded(
            //widget che occupa tutto lo spazio rimanente lungo l'asse orrizontale
            //MAPPA
            child: _NavItem(
              //widget privato che rappresenta un singolo elemento della barra
              icon: Icons.location_on, //icona
              label: 'Mappa', //etichetta
              isSelected:
                  selected == SezioniNavbar.mappa, //true se è selezionata
              //al tap, viene richiamata la callback onSectionSelected con l'argomento SezioniNavbar.mappa
              //(questo cambierà lo stato della sezione selezionata nel widget genitore)
              onTap: () {
                onSectionSelected(SezioniNavbar.mappa);
              },
            ),
          ),
          Expanded(
            //SALVATI
            child: _NavItem(
              icon: Icons.bookmark_border,
              label: 'Salvati',
              isSelected: selected == SezioniNavbar.salvati,
              onTap: () => onSectionSelected(SezioniNavbar.salvati),
            ),
          ),
          Expanded(
            //CERCA
            child: _NavItem(
              icon: Icons.search,
              label: 'Cerca',
              isSelected: selected == SezioniNavbar.cerca,
              onTap: () => onSectionSelected(SezioniNavbar.cerca),
            ),
          ),
          Expanded(
            //PROFILO
            child: _NavItem(
              icon: Icons.account_circle_outlined,
              label: 'Profilo',
              isSelected: selected == SezioniNavbar.profilo,
              onTap: () => onSectionSelected(SezioniNavbar.profilo),
            ),
          ),
        ],
      ),
    );
  }
}

//widget privato che rappresenta il singolo elemento (icona + etichetta) della navbar
class _NavItem extends StatelessWidget {
  final IconData icon; //icona dell'elemento
  final String label; //etichetta dell'elemento
  final bool isSelected; //true se questo è l'elemento attivo
  final VoidCallback onTap; //callback richiamata al tap dell'elemento

  //costruttore della classe
  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  //METODO DI BUILD DEL ITEM DELLA NAVBAR
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      //widget che gestisce il tap
      onTap: onTap,
      //fa si che tutta l'area del widget sia "cliccabile", non solo l'icona/testo
      child: AnimatedContainer(
        //container animato per selezione
        duration: const Duration(
          milliseconds: 200, //durata
        ), //transizione "morbida" quando cambia la selezione
        padding: const EdgeInsets.symmetric(
          vertical: 8,
          horizontal: 6,
        ), //padding
        decoration: BoxDecoration(
          //sfondo leggermente più scuro solo per l'elemento selezionato
          color: isSelected ? Color.fromARGB(93, 0, 0, 0) : Colors.transparent,
          borderRadius: BorderRadius.circular(
            24,
          ), //raggio degli angoli del container selezionatoo
        ),
        child: Column(
          //colonna (qui icona+label)
          mainAxisSize: MainAxisSize
              .min, //allineamento verticale dei figli (min indica che sarà tanto alto quanto la somma delle altezze dei suoi figli)
          children: [
            Icon(
              //icona dell'elemento
              icon,
              color: isSelected ? Color(0xFFE0FF1A) : Colors.white, //colore
              size: 22,
            ),
            const SizedBox(height: 4), //spazio tra icona ed etichetta
            Text(
              //etichetta dell'elemento
              label,
              style: TextStyle(
                fontFamily: 'Chakra Petch',
                color: isSelected ? Color(0xFFE0FF1A) : Colors.white,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
