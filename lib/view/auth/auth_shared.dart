import 'package:flutter/material.dart';

// ==========================================
// COSTANTI DI STILE CONDIVISE DALLE SCHERMATE DI AUTENTICAZIONE
// (header verde scuro arrotondato + corpo bianco)
// ==========================================
const Color authHeaderColor = Color(0xFF002821); //verde scuro dell'header
const Color authAccentColor = Color(
  0xFFE0FF1A,
); //giallo-verde (colore secondario)
const Color authBodyColor = Colors.white; //sfondo del corpo della schermata
const Color authBorderColor = Color(0xFF1A1A1A); //bordo nero dei campi/pulsanti

/// Header arrotondato con il logo "FUELLY", identico nelle schermate
/// di login e registrazione.
class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key});

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double
          .infinity, //larghezza al max (infinity indica la larghezza massima che il widget padre può consentire)
      padding: const EdgeInsets.symmetric(vertical: 56), //padding
      decoration: const BoxDecoration(
        //stile del container
        color: authHeaderColor,
        borderRadius: BorderRadius.only(
          //arrotondamento
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
      ),
      child: const Center(
        //testo FUELLY centrato
        child: Text(
          'FUELLY',
          style: TextStyle(
            color: authAccentColor,
            fontSize: 48,
            fontWeight: FontWeight.bold,
            fontFamily: 'Chakra Petch',
            fontStyle: FontStyle.italic,
          ),
        ),
      ),
    );
  }
}

/// Titolo di sezione (es. "ACCEDI CON IL TUO ACCOUNT")
class AuthSectionTitle extends StatelessWidget {
  final String text;

  const AuthSectionTitle(this.text, {super.key});

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Colors.black,
        fontSize: 19,
        fontWeight: FontWeight.bold,
        fontFamily: 'Chakra Petch',
        fontStyle: FontStyle.italic,
      ),
    );
  }
}

///textbox usata per inserire i dati di accesso (email e password)
class AuthTextField extends StatefulWidget {
  final TextEditingController controller; //controller del campo
  final String hint; //placeholder del campo
  final bool isPassword; //se true, mostra il toggle per la visibilità
  final TextInputType keyboardType; //tipo di tastiera da mostrare
  final IconData icon; //icona da mostrare a sinistra del campo

  //costruttore del widget
  const AuthTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
  });

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

///stato dell'AuthTextField
class _AuthTextFieldState extends State<AuthTextField> {
  bool _obscured = true; //booleano per nascondere/mostrare la password

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    return TextField(
      //textbox
      controller: widget.controller,
      obscureText:
          widget.isPassword &&
          _obscured, //oscurare il testo o meno in base all valore di _obscured e isPassword
      keyboardType: widget
          .keyboardType, //tipo di tastiera da mostrare (se completa o quella con soli numeri)
      style: const TextStyle(
        color: Colors.black,
        fontFamily: 'DMSans',
      ), //stile del font
      decoration: InputDecoration(
        //stile della textbox
        hintText: widget.hint,
        hintStyle: const TextStyle(color: Colors.black45, fontFamily: 'DMSans'),
        prefixIcon: Icon(widget.icon, color: Colors.black87, size: 22),
        suffixIcon:
            widget
                .isPassword //icona da mettere alla fine del campo
            ? IconButton(
                icon: Icon(
                  _obscured
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.black54,
                ),
                onPressed: () => setState(
                  () => _obscured = !_obscured,
                ), //cambia lo stato di _obscured se viene cliccato l'ìcona
              )
            : null, //se non è un campo password, non mostro alcuna icona alla fine
        filled: true,
        fillColor: Colors.white, //colore di sfondo
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: authBorderColor),
        ),
        //vari bordi della textbox in base allo stato (normale, cliccato ect.)
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: authBorderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: authBorderColor, width: 1.5),
        ),
        //padding interno alla textbox
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
      ),
    );
  }
}

///pulsante di "submit" del login/registrazione
class AuthPrimaryButton extends StatelessWidget {
  final String label; //testo del pulsante
  final VoidCallback? onPressed; //azione da eseguire al click
  final bool isLoading; //booleano per lo stato di caricamento

  //costruttore del widget
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed, //azione al click
        //stile del pulsante
        style: ElevatedButton.styleFrom(
          backgroundColor: authAccentColor,
          foregroundColor: Colors.black,
          disabledBackgroundColor: authAccentColor.withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          elevation: 0,
        ),
        //contenuto del pulsante (se si carica, mostro un loader, altrimenti mostro il testo)
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.black,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  fontFamily: 'DMSans',
                ),
              ),
      ),
    );
  }
}

///link testuale centrato usato per passare da login a registrazione (e viceversa)
class AuthSwitchLink extends StatelessWidget {
  final String prefixText; //es. "Non hai un account? "
  final String actionText; //es. "Registrati!"
  final VoidCallback? onPressed;

  const AuthSwitchLink({
    super.key,
    required this.prefixText,
    required this.actionText,
    required this.onPressed,
  });

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      child: Text.rich(
        TextSpan(
          text: prefixText,
          style: const TextStyle(color: Colors.black54, fontFamily: 'DMSans'),
          children: [
            TextSpan(
              text: actionText,
              style: const TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Trasforma un'eccezione di autenticazione di Supabase in un messaggio
/// leggibile da mostrare all'utente.
String authErrorMessage(Object error) {
  final msg = error.toString().toLowerCase();
  if (msg.contains('invalid login credentials')) {
    return 'Credenziali errate. Controlla email e password.';
  }
  if (msg.contains('user already registered')) {
    return 'Esiste già un account con questa email.';
  }
  if (msg.contains('password should be at least')) {
    return 'La password deve avere almeno 6 caratteri.';
  }
  if (msg.contains('socketexception') || msg.contains('network')) {
    return 'Connessione assente. Controlla la rete e riprova.';
  }
  return 'Si è verificato un errore. Riprova.';
}
