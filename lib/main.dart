import 'package:flutter/material.dart';
// Importamos la nueva pantalla de seguridad para pacientes
import 'pantalla_auth_paciente.dart';

void main() {
  runApp(const TeledermatologiaApp());
}

class TeledermatologiaApp extends StatelessWidget {
  const TeledermatologiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Teledermatología',
      theme: ThemeData(primarySwatch: Colors.teal, useMaterial3: true),
      // --- CORRECCIÓN DEFINITIVA: Aquí le decimos que inicie en el Portal del Paciente ---
      home: const PantallaAuthPaciente(),
      // -----------------------------------------------------------------------------------
      debugShowCheckedModeBanner: false,
    );
  }
}
