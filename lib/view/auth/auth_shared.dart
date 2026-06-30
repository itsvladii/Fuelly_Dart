import 'package:flutter/material.dart';

// ==========================================
// COSTANTI DI STILE CONDIVISE DALLE SCHERMATE DI AUTENTICAZIONE
// (header verde scuro arrotondato + corpo bianco, come nella versione Kotlin)
// ==========================================

const Color authHeaderColor = Color(0xFF002821); //verde scuro dell'header
const Color authAccentColor = Color(0xFFE0FF1A); //giallo-verde "brand"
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
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 56),
      decoration: const BoxDecoration(
        color: authHeaderColor,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
      ),
      child: const Center(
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

/// Titolo di sezione (es. "ACCEDI CON IL TUO ACCOUNT"), in stile
/// bold/corsivo coerente con il resto del brand.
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

/// Campo di testo outlined su sfondo bianco con bordo nero arrotondato,
/// icona a sinistra e (per le password) pulsante per mostrare/nascondere
/// il testo inserito.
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

class _AuthTextFieldState extends State<AuthTextField> {
  bool _obscured = true; //booleano per nascondere/mostrare la password

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: widget.isPassword && _obscured,
      keyboardType: widget.keyboardType,
      style: const TextStyle(color: Colors.black, fontFamily: 'DMSans'),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: const TextStyle(color: Colors.black45, fontFamily: 'DMSans'),
        prefixIcon: Icon(widget.icon, color: Colors.black87, size: 22),
        suffixIcon: widget.isPassword
            ? IconButton(
                icon: Icon(
                  _obscured
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.black54,
                ),
                onPressed: () => setState(() => _obscured = !_obscured),
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: authBorderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: authBorderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: authBorderColor, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
      ),
    );
  }
}

/// Pulsante principale (pieno, colore accent) usato per le azioni di
/// login/registrazione, con stato di caricamento integrato.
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
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: authAccentColor,
          foregroundColor: Colors.black,
          disabledBackgroundColor: authAccentColor.withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          elevation: 0,
        ),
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

/// Pulsante outlined per l'accesso/registrazione con Google, con il logo
/// "G" multicolore disegnato a mano (senza dipendere da asset esterni).
class AuthGoogleButton extends StatelessWidget {
  final String label; //testo del pulsante
  final VoidCallback? onPressed; //azione da eseguire al click

  //costruttore del widget
  const AuthGoogleButton({super.key, required this.label, this.onPressed});

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.black,
          side: const BorderSide(color: authBorderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const _GoogleLogo(size: 20),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                fontFamily: 'DMSans',
                color: Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

//widget privato che disegna la "G" multicolore di Google senza asset esterni
class _GoogleLogo extends StatelessWidget {
  final double size;
  const _GoogleLogo({required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double r = size.width / 2;
    final Offset center = Offset(r, r);
    final double strokeWidth = size.width * 0.22;
    final Rect rect = Rect.fromCircle(
      center: center,
      radius: r - strokeWidth / 2,
    );

    void drawArc(double startDeg, double sweepDeg, Color color) {
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        rect,
        startDeg * 3.1415926535 / 180,
        sweepDeg * 3.1415926535 / 180,
        false,
        paint,
      );
    }

    //i quattro archi colorati del logo Google ("G")
    drawArc(-45, 90, const Color(0xFF4285F4)); //blu
    drawArc(45, 90, const Color(0xFF34A853)); //verde
    drawArc(135, 70, const Color(0xFFFBBC05)); //giallo
    drawArc(205, 110, const Color(0xFFEA4335)); //rosso

    //barretta orizzontale della "G"
    final barPaint = Paint()..color = const Color(0xFF4285F4);
    canvas.drawRect(
      Rect.fromLTWH(r, r - strokeWidth / 2, r * 0.95, strokeWidth),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Link testuale centrato usato per passare da login a registrazione
/// (e viceversa), con la parte finale evidenziata in grassetto.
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
