import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import 'pantalla_auth_paciente.dart';

class PantallaHistorialPaciente extends StatefulWidget {
  const PantallaHistorialPaciente({super.key});

  @override
  State<PantallaHistorialPaciente> createState() =>
      _PantallaHistorialPacienteState();
}

class _PantallaHistorialPacienteState extends State<PantallaHistorialPaciente> {
  List historial = [];
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    obtenerHistorial();
  }

  Future<void> obtenerHistorial() async {
    setState(() {
      cargando = true;
    });
    try {
      var url = Uri.parse(
        'https://servidor-teledermatologia.onrender.com/pacientes/1/historial',
      );
      var response = await http.get(url);

      if (response.statusCode == 200) {
        setState(() {
          historial = json.decode(response.body);
          cargando = false;
        });
      } else {
        throw Exception('Error del servidor: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        cargando = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al conectar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _abrirSalaVirtual(String textoPlanManejo) async {
    RegExp regExp = RegExp(r'(https:\/\/meet\.jit\.si\/[^\s]+)');
    var coincidencia = regExp.firstMatch(textoPlanManejo);

    if (coincidencia != null) {
      String? urlString = coincidencia.group(0);
      if (urlString != null) {
        final Uri url = Uri.parse(urlString);
        if (await canLaunchUrl(url)) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
        } else {
          throw 'No se pudo abrir el enlace $urlString';
        }
      }
    }
  }

  // FUNCIÓN VISUAL: Determinar el color de la urgencia
  Color _obtenerColorUrgencia(String? nivel) {
    if (nivel == null) return Colors.blue[800]!;
    if (nivel.contains('Rojo')) return Colors.red[700]!;
    if (nivel.contains('Amarillo')) return Colors.orange[700]!;
    if (nivel.contains('Verde')) return Colors.green[700]!;
    return Colors.blue[800]!;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Mi Reporte Médico'),
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: cargando
          ? Center(child: CircularProgressIndicator(color: Colors.blue[800]))
          : historial.isEmpty
          ? const Center(child: Text('Aún no has enviado casos clínicos.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: historial.length,
              itemBuilder: (context, index) {
                var caso = historial[index];
                bool evaluado = caso['estado'] == 'evaluado';
                String urgencia = caso['nivel_urgencia'] ?? 'Pendiente';

                String urlImagen =
                    'https://servidor-teledermatologia.onrender.com/${caso['url_fotografia']}?token=${SessionManager.token}';
                bool contieneVideollamada = caso['plan_manejo']
                    .toString()
                    .contains('meet.jit.si');

                // SEPARACIÓN INTELIGENTE DEL DIAGNÓSTICO Y EL PUNTAJE TÉCNICO
                String diagnosticoBruto =
                    caso['diagnostico'] ?? 'En revisión por el especialista.';
                List<String> partesDiagnostico = diagnosticoBruto.split(' | ');
                String diagnosticoPaciente = partesDiagnostico[0];
                String reporteTecnico = partesDiagnostico.length > 1
                    ? partesDiagnostico[1]
                    : '';

                return Card(
                  elevation: evaluado ? 4 : 1,
                  margin: const EdgeInsets.only(bottom: 24),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: evaluado
                          ? _obtenerColorUrgencia(urgencia)
                          : Colors.grey[300]!,
                      width: 2,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ENCABEZADO DE LA TARJETA
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                urlImagen,
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(Icons.broken_image, size: 60),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Caso Clínico #${caso['id_caso']}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                  Text(
                                    evaluado
                                        ? 'Evaluación Completada'
                                        : 'Caso en Revisión',
                                    style: TextStyle(
                                      color: evaluado
                                          ? _obtenerColorUrgencia(urgencia)
                                          : Colors.grey[600],
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 30, thickness: 1),

                        // CONTENIDO DEL DIAGNÓSTICO
                        Text(
                          '🩺 Diagnóstico Clínico:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[900],
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          diagnosticoPaciente,
                          style: TextStyle(
                            fontSize: 15,
                            color: evaluado ? Colors.black87 : Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 16),

                        Text(
                          '💊 Plan de Manejo:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[900],
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          caso['plan_manejo'] ?? 'A la espera de indicaciones.',
                          style: TextStyle(
                            fontSize: 15,
                            color: evaluado ? Colors.black87 : Colors.grey,
                          ),
                        ),

                        // SECCIÓN TÉCNICA (Oculta por defecto)
                        if (reporteTecnico.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Theme(
                            data: Theme.of(
                              context,
                            ).copyWith(dividerColor: Colors.transparent),
                            child: ExpansionTile(
                              tilePadding: EdgeInsets.zero,
                              title: const Text(
                                'Ver detalles técnicos de IA / Stolz',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[200],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    reporteTecnico,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontFamily: 'monospace',
                                      color: Colors.black54,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        // BOTÓN DE VIDEOLLAMADA
                        if (contieneVideollamada) ...[
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: () =>
                                _abrirSalaVirtual(caso['plan_manejo']),
                            icon: const Icon(Icons.video_camera_front),
                            label: const Text('Entrar a Videoconsulta'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red[700],
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: obtenerHistorial,
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        child: const Icon(Icons.refresh),
      ),
    );
  }
}
