import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../main.dart' show MyApp;
import 'auth/auth_shared.dart';
import 'auth/login_screen.dart';
import 'auth/register_screen.dart';
import 'components/bottom_navbar.dart';
import 'salvati_activity.dart';

//schermata profilo
class ProfiloActivity extends StatefulWidget {
  final LatLng? userLocation;

  const ProfiloActivity({super.key, this.userLocation});

  @override
  State<ProfiloActivity> createState() => _ProfiloActivityState();
}

class _ProfiloActivityState extends State<ProfiloActivity> {
  bool _isLoggingOut = false;

  Future<void> _logout() async {
    setState(() => _isLoggingOut = true);
    try {
      await Supabase.instance.client.auth.signOut();
      if (!mounted) return;
      //torno alla splash (MyApp), che ricarica posizione + stazioni e,
      //non trovando più una sessione attiva, porta al login.
      //(TODO:non proprio elegante, in quanto deve ricaricare tutto, ma funziona. da vedere se ci sono alternative)
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MyApp()),
        (route) => false,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Errore durante il logout.'),
            duration: Duration(seconds: 1),
          ),
        );
      }
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user =
        Supabase.instance.client.auth.currentUser; //ottengo l'utente loggato
    //ottengo il nome dell'utente, se non c'è prendo l'email, se non c'è metto "Utente"
    final nome =
        user?.userMetadata?['full_name'] as String? ?? user?.email ?? 'Utente';

    return Scaffold(
      backgroundColor: const Color(0xFF002821),
      appBar: AppBar(
        backgroundColor: const Color(0xFF002821),
        elevation: 0,
        title: const Text(
          'Profilo',
          style: TextStyle(
            color: authAccentColor,
            fontFamily: 'Chakra Petch',
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: user != null
                  ? _buildCard(nome, user.email ?? '')
                  : _buildLoggedOutView(),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            left: 16,
            right: 16,
            bottom: 16 + MediaQuery.of(context).viewPadding.bottom,
            child: BottomNavBar(
              selected: SezioniNavbar.profilo,
              onSectionSelected: (section) {
                if (section == SezioniNavbar.mappa) {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                } else if (section == SezioniNavbar.salvati) {
                  if (widget.userLocation != null) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) =>
                            SalvatiActivity(userLocation: widget.userLocation!),
                      ),
                    );
                  } else {
                    // Se non ho la posizione, torno alla mappa che la gestirà
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  }
                }
                // TODO: qui andrà gestita la navigazione verso Cerca quando sarà pronta
              },
            ),
          ),
        ],
      ),
    );
  }

  //card bianca con avatar, nome, email e pulsante logout
  Widget _buildCard(String nome, String email) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          //AVATAR
          CircleAvatar(
            radius: 40,
            backgroundColor: authAccentColor,
            child: const Icon(
              Icons.person_outline,
              size: 48,
              color: Color(0xFF002821),
            ),
          ),
          const SizedBox(height: 16),
          //NOME
          Text(
            nome,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: 'Chakra Petch',
            ),
          ),
          const SizedBox(height: 4),
          //EMAIL
          Text(
            email,
            style: const TextStyle(color: Colors.black54, fontFamily: 'DMSans'),
          ),
          const SizedBox(height: 24),
          //LOGOUT
          AuthPulsante(
            label: 'Esci',
            isLoading: _isLoggingOut,
            onPressed: _logout,
          ),
        ],
      ),
    );
  }

  //vista ospite
  Widget _buildLoggedOutView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.account_circle_outlined,
          size: 80,
          color: Colors.white30,
        ),
        const SizedBox(height: 16),
        const Text(
          'Accedi per vedere il tuo profilo',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70, fontFamily: 'DMSans'),
        ),
        const SizedBox(height: 28),
        AuthPulsante(
          label: 'Accedi',
          onPressed: () async {
            await Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const LoginActivity()));
            if (mounted) setState(() {});
          },
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: OutlinedButton(
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const RegistrazioneActivity(),
                ),
              );
              if (mounted) setState(() {});
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white38),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            child: const Text(
              'Registrati',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontFamily: 'DMSans',
              ),
            ),
          ),
        ),
      ],
    );
  }
}
