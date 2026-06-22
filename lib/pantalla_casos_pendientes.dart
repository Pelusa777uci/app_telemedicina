import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'pantalla_detalle.dart';
import 'pantalla_auth_paciente.dart';

class PantallaCasosPendientes extends StatefulWidget {
  const PantallaCasosPendientes({super.key});

  @override
  State<PantallaCasosPendientes> createState() =>
      _PantallaCasosPendientesState();
}

class _PantallaCasosPendientesState extends State<PantallaCasosPendientes> {
  List casos = [];
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    obtenerCasos();
  }

  Future<void> obtenerCasos() async {
    setState(() {
      cargando = true;
    });
    try {
      var url = Uri.parse(
        'https://servidor-teledermatologia.onrender.com/casos/pendientes',
      );
      var response = await http.get(url);

      if (response.statusCode == 200) {
        setState(() {
          List data = json.decode(response.body);

          // ORDENAMIENTO DE TRIAJE: Los casos con mayor riesgo de IA van primero
          data.sort(
            (a, b) => (b['ia_riesgo'] ?? 0).compareTo(a['ia_riesgo'] ?? 0),
          );

          casos = data;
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

  // Traductor de colores de la IA a colores visuales de Flutter
  Color _obtenerColorIA(String? colorStr) {
    if (colorStr == 'rojo') return Colors.red[700]!;
    if (colorStr == 'amarillo') return Colors.orange[800]!;
    if (colorStr == 'verde') return Colors.green[700]!;
    return Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bandeja de Triaje IA'),
        backgroundColor: Colors.teal[800],
        foregroundColor: Colors.white,
      ),
      body: cargando
          ? const Center(child: CircularProgressIndicator(color: Colors.teal))
          : casos.isEmpty
          ? const Center(child: Text('No hay casos clínicos pendientes.'))
          : ListView.builder(
              itemCount: casos.length,
              itemBuilder: (context, index) {
                var caso = casos[index];

                // AQUÍ ESTÁ LA MAGIA: Agregamos el token a la URL de la imagen
                String urlImagen =
                    'https://servidor-teledermatologia.onrender.com/${caso['url_fotografia']}?token=${SessionManager.token}';

                // Extraemos los datos de la IA
                double riesgo = caso['ia_riesgo'] != null
                    ? caso['ia_riesgo'].toDouble()
                    : 0.0;
                String alerta = caso['ia_alerta'] ?? 'Análisis no disponible';
                Color colorNotificacion = _obtenerColorIA(caso['ia_color']);

                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 8,
                  ),
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    // Borde lateral del color del triaje
                    side: BorderSide(
                      color: colorNotificacion.withOpacity(0.4),
                      width: 1.5,
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        urlImagen,
                        width: 65,
                        height: 65,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                              Icons.broken_image,
                              size: 40,
                              color: Colors.grey,
                            ),
                      ),
                    ),
                    title: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          caso['paciente'] ?? 'Paciente',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        // Etiqueta del Porcentaje
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colorNotificacion.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${riesgo.toStringAsFixed(1)}%',
                            style: TextStyle(
                              color: colorNotificacion,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Síntomas: ${caso['sintomas'] ?? ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          // Alerta de IA
                          Row(
                            children: [
                              Icon(
                                Icons.memory,
                                size: 16,
                                color: colorNotificacion,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  alerta,
                                  style: TextStyle(
                                    color: colorNotificacion,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PantallaDetalle(caso: caso),
                        ),
                      ).then((_) => obtenerCasos());
                    },
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: obtenerCasos,
        backgroundColor: Colors.teal[800],
        foregroundColor: Colors.white,
        child: const Icon(Icons.refresh),
      ),
    );
  }
}
