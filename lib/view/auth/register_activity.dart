import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/benzinaio.dart';
import '../../models/colonninaEV.dart';
import 'auth_shared.dart';
import 'login_activity.dart';

//schermata di registrazione
class RegistrazioneActivity extends StatefulWidget {
  final List<Benzinaio>? gasStations; //lista benzinai
  final List<ColonninaEV>? evStations; //lista colonnine EV
  final LatLng? userLocation; //localizzazione dell'utente

  //costruttore del widget
  const RegistrazioneActivity({
    super.key,
    this.gasStations,
    this.evStations,
    this.userLocation,
  });

  //stato del widget
  @override
  State<RegistrazioneActivity> createState() => _RegistrazioneActivityState();
}

class _RegistrazioneActivityState extends State<RegistrazioneActivity> {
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

    //verifico che la password sia di almeno 6 caratteri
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
          builder: (context) => LoginActivity(
            listaBenzinai: widget.gasStations,
            listaColonnine: widget.evStations,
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
                    const AuthTitoloSezione('CREA IL TUO ACCOUNT'),
                    const SizedBox(height: 28),

                    //CAMPO NOME
                    AuthTextBox(
                      controller: _nomeController,
                      hint: 'Nome',
                      icon: Icons.person_outline,
                    ),
                    const SizedBox(height: 16),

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
                      hint: 'Password (min. 6 caratteri)',
                      icon: Icons.shield_outlined,
                      isPassword: true,
                    ),
                    const SizedBox(height: 24),

                    //PULSANTE REGISTRATI
                    AuthPulsante(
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
                                //se ho cliccato Accedi, passo alla schermata di login
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (context) => LoginActivity(
                                      listaBenzinai: widget.gasStations,
                                      listaColonnine: widget.evStations,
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
