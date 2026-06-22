import 'package:flutter/material.dart';
import 'pantalla_simular_paciente.dart';
import 'pantalla_historial_paciente.dart'; // <-- Aquí está la nueva importación
import 'pantalla_casos_pendientes.dart';

class PantallaPrincipal extends StatelessWidget {
  const PantallaPrincipal({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Plataforma de Teledermatología'),
        backgroundColor: Colors.teal[800],
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(25.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.health_and_safety, size: 80, color: Colors.teal[800]),
            const SizedBox(height: 40),

            // BOTÓN 1: ROL PACIENTE - ENVIAR CASO
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PantallaSimularPaciente(),
                  ),
                );
              },
              icon: const Icon(Icons.assignment_ind, size: 24),
              label: const Text(
                'Módulo Paciente: Captura Clínica',
                style: TextStyle(fontSize: 16),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal[600],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 15),

            // BOTÓN 2: ROL PACIENTE - VER RESULTADOS
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PantallaHistorialPaciente(),
                  ),
                );
              },
              icon: const Icon(Icons.receipt_long, size: 24),
              label: const Text(
                'Módulo Paciente: Mis Resultados',
                style: TextStyle(fontSize: 16),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors
                    .blue[700], // Color azul para diferenciarlo visualmente
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(
              height: 40,
            ), // Separador más amplio para dividir roles
            const Divider(thickness: 2),
            const SizedBox(height: 20),

            // BOTÓN 3: ROL MÉDICO - BANDEJA DE TRIAJE
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PantallaCasosPendientes(),
                  ),
                );
              },
              icon: const Icon(Icons.local_hospital, size: 24),
              label: const Text(
                'Módulo Médico: Bandeja de Triaje',
                style: TextStyle(fontSize: 16),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal[900],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
