import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/benzinaio.dart';
import '../../models/colonninaEV.dart';
import 'auth_shared.dart';
import 'login_screen.dart';

//schermata di registrazione (equivalente Flutter di RegistrazioneActivity.kt).
//Accetta gli stessi parametri opzionali "di avvio" di LoginScreen, in modo
//da poterli propagare quando si torna alla schermata di login.
class RegisterScreen extends StatefulWidget {
  final List<Benzinaio>? gasStations;
  final List<ColonninaEV>? evStations;
  final LatLng? userLocation;

  const RegisterScreen({
    super.key,
    this.gasStations,
    this.evStations,
    this.userLocation,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  //controller per il campo nome
  final TextEditingController _nomeController = TextEditingController();
  //controller per il campo email
  final TextEditingController _emailController = TextEditingController();
  //controller per il campo password
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false; //booleano per lo stato di caricamento

  //funzione di pulizia del widget (libero i controller dalla memoria)
  @override
  void dispose() {
    _nomeController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  //funzione che gestisce la registrazione di un nuovo utente
  Future<void> _registrati() async {
    final nome = _nomeController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    //verifico che tutti i campi siano popolati
    if (nome.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Compila tutti i campi.')));
      return;
    }

    //verifico che la password sia di almeno 6 caratteri (stesso vincolo della versione Kotlin)
    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La password deve avere almeno 6 caratteri.'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      //registro l'utente tramite Supabase, salvando il nome nei metadati
      //(stessa logica di "full_name" usata in RegistrazioneActivity.kt)
      await Supabase.instance.client.auth.signUp(
        email: email,
        password: password,
        data: {'full_name': nome},
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registrazione completata! Effettua il login.'),
        ),
      );
      //torno alla schermata di login una volta registrato
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => LoginScreen(
            gasStations: widget.gasStations,
            evStations: widget.evStations,
            userLocation: widget.userLocation,
          ),
        ),
      );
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
                    const AuthSectionTitle('CREA IL TUO ACCOUNT'),
                    const SizedBox(height: 28),

                    //CAMPO NOME
                    AuthTextField(
                      controller: _nomeController,
                      hint: 'Nome',
                      icon: Icons.person_outline,
                    ),
                    const SizedBox(height: 16),

                    //CAMPO EMAIL
                    AuthTextField(
                      controller: _emailController,
                      hint: 'Email',
                      icon: Icons.alternate_email,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 16),

                    //CAMPO PASSWORD
                    AuthTextField(
                      controller: _passwordController,
                      hint: 'Password (min. 6 caratteri)',
                      icon: Icons.shield_outlined,
                      isPassword: true,
                    ),
                    const SizedBox(height: 24),

                    //PULSANTE REGISTRATI
                    AuthPrimaryButton(
                      label: 'Registrati',
                      isLoading: _isLoading,
                      onPressed: _registrati,
                    ),
                    const SizedBox(height: 8),

                    //LINK AL LOGIN
                    Center(
                      child: AuthSwitchLink(
                        prefixText: 'Hai già un account? ',
                        actionText: 'Accedi!',
                        onPressed: _isLoading
                            ? null
                            : () {
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (context) => LoginScreen(
                                      gasStations: widget.gasStations,
                                      evStations: widget.evStations,
                                      userLocation: widget.userLocation,
                                    ),
                                  ),
                                );
                              },
                      ),
                    ),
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
