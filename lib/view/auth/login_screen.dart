import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/benzinaio.dart';
import '../../models/colonninaEV.dart';
import '../maps_activity.dart';
import 'auth_shared.dart';
import 'register_screen.dart';

//schermata di login
class LoginActivity extends StatefulWidget {
  final List<Benzinaio>? listaBenzinai; //lista benzinai
  final List<ColonninaEV>? listaColonnine; //lista colonnine EV
  final LatLng? userLocation;

  //costruttore del widget
  const LoginActivity({
    super.key,
    this.listaBenzinai,
    this.listaColonnine,
    this.userLocation,
  });

  //stato del widget
  @override
  State<LoginActivity> createState() => _LoginActivityState();
}

//stato dell'LoginScreen
class _LoginActivityState extends State<LoginActivity> {
  //controller per il campo email
  final TextEditingController _emailController = TextEditingController();
  //controller per il campo password
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false; //booleano per lo stato di caricamento

  //verifico se ho la lista di benzinai e colonnine gia carica (questo indica che la schermata di login è caricata dopo lo splash)
  //ci permette di passare da login alla mappa con la lista di stazioni gia caricata dallo splash
  bool get _isStartupGate =>
      widget.listaBenzinai != null && widget.listaColonnine != null;

  //funzione di pulizia del widget (libero i controller dalla memoria)
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  //funzione privata che prosegue verso la mappa (se siamo nel flusso di avvio)
  //oppure chiude semplicemente la schermata di login
  void _passaMappa({required bool loggedIn}) {
    if (_isStartupGate) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          //passo alla MapsActivity
          builder: (context) => MapsActivity(
            listaBenzinai: widget.listaBenzinai!,
            listaColonnineEV: widget.listaColonnine!,
            userLocation: widget.userLocation!,
          ),
        ),
      );
    } else {
      Navigator.of(context).pop(loggedIn);
    }
  }

  //funzione privata che gestisce il login manuale tramite email e password
  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    //verifico che i campi siano popolati
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inserisci email e password.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      //eseguo il login tramite Supabase
      await Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (!mounted) return;
      _passaMappa(loggedIn: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  //metodo principale di costruzione dell'UI
  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Color(
          0xFF002821,
        ), //status bar trasparente (solo in Android)
        statusBarIconBrightness:
            Brightness.light, //icone in light mode (solo in Android)
        statusBarBrightness:
            Brightness.dark, //status bar in dark mode (solo in iOS)
      ),
    );

    return Scaffold(
      backgroundColor: authBodyColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              //HEADER VERDE CON LOGO
              const AuthHeader(),
              const SizedBox(height: 28),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    //TITOLO
                    const AuthTitoloSezione('ACCEDI CON IL TUO ACCOUNT'),
                    const SizedBox(height: 28),

                    //CAMPO EMAIL
                    AuthTextBox(
                      controller: _emailController,
                      hint: 'Email',
                      icon: Icons.alternate_email,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 16),

                    //CAMPO PASSWORD
                    AuthTextBox(
                      controller: _passwordController,
                      hint: 'Password',
                      icon: Icons.shield_outlined,
                      isPassword: true,
                    ),
                    const SizedBox(height: 24),

                    //PULSANTE ACCEDI
                    AuthPulsante(
                      label: 'Accedi',
                      isLoading: _isLoading,
                      onPressed: _login,
                    ),
                    const SizedBox(height: 8),

                    //LINK ALLA REGISTRAZIONE
                    Center(
                      child: AuthSwitchLink(
                        prefixText: 'Non hai un account? ',
                        actionText: 'Registrati!',
                        onPressed: _isLoading
                            ? null
                            : () {
                                //se ho cliccato Registrati, passo alla schermata di registrazione
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (context) => RegistrazioneActivity(
                                      gasStations: widget.listaBenzinai,
                                      evStations: widget.listaColonnine,
                                      userLocation: widget.userLocation,
                                    ),
                                  ),
                                );
                              },
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Divider(color: Colors.black12),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
