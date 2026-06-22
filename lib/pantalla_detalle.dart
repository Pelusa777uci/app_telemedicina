import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'pantalla_auth_paciente.dart';

class PantallaDetalle extends StatefulWidget {
  final Map caso;

  const PantallaDetalle({super.key, required this.caso});

  @override
  State<PantallaDetalle> createState() => _PantallaDetalleState();
}

class _PantallaDetalleState extends State<PantallaDetalle> {
  final _diagnosticoController = TextEditingController();
  final _planManejoController = TextEditingController();
  String _nivelUrgencia = 'Verde (Baja Prioridad)';
  bool _enviando = false;

  // --- VARIABLES REGLA ABCD DE STOLZ ---
  int _asimetriaStolz = 0; // 0 a 2 ejes
  int _bordesStolz = 0; // 0 a 8 segmentos
  int _coloresStolz = 1; // 1 a 6 colores
  int _estructurasStolz = 1; // 1 a 5 estructuras

  // Motor de cálculo matemático TDS
  double _calcularTDS() {
    return (_asimetriaStolz * 1.3) +
        (_bordesStolz * 0.1) +
        (_coloresStolz * 0.5) +
        (_estructurasStolz * 0.5);
  }

  // Interpretador clínico
  String _interpretarTDS(double tds) {
    if (tds < 4.75) return "Lesión Benigna";
    if (tds <= 5.45) return "Sospechosa (Seguimiento o Biopsia)";
    return "Altamente Sugestiva de Melanoma";
  }

  Color _colorTDS(double tds) {
    if (tds < 4.75) return Colors.green[700]!;
    if (tds <= 5.45) return Colors.orange[800]!;
    return Colors.red[700]!;
  }

  Future<void> enviarEvaluacion() async {
    if (_diagnosticoController.text.isEmpty ||
        _planManejoController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Por favor, completa el diagnóstico y el plan de manejo.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _enviando = true;
    });

    double tdsFinal = _calcularTDS();
    String interpretacion = _interpretarTDS(tdsFinal);

    // Construimos el reporte médico anexando los cálculos
    String reporteStolz =
        "Puntaje Stolz (TDS): ${tdsFinal.toStringAsFixed(2)} - $interpretacion "
        "[A:$_asimetriaStolz, B:$_bordesStolz, C:$_coloresStolz, D:$_estructurasStolz]";

    try {
      var url = Uri.parse(
        'https://servidor-teledermatologia.onrender.com/casos/${widget.caso['id_caso']}/evaluar',
      );

      var response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "medico_id": 1,
          "diagnostico": "${_diagnosticoController.text} | $reporteStolz",
          "plan_manejo": _planManejoController.text,
          "nivel_urgencia": _nivelUrgencia,
        }),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Evaluación clínica registrada con éxito'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      } else {
        throw Exception('Error ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al enviar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _enviando = false;
      });
    }
  }

  Color _obtenerColorUrgencia() {
    if (_nivelUrgencia.contains('Rojo')) return Colors.red[700]!;
    if (_nivelUrgencia.contains('Amarillo')) return Colors.orange[700]!;
    return Colors.green[700]!;
  }

  // Constructor de menús desplegables para Stolz
  Widget _buildStolzSelector({
    required String titulo,
    required String subtitulo,
    required int valorActual,
    required List<int> opciones,
    required Function(int?) onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitulo,
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                ),
              ],
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            flex: 1,
            child: DropdownButtonFormField<int>(
              value: valorActual,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              items: opciones
                  .map(
                    (e) => DropdownMenuItem(
                      value: e,
                      child: Text(
                        e.toString(),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  // Constructor de la leyenda visual
  Widget _buildLeyendaItem(Color color, String rango, String descripcion) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        children: [
          Icon(Icons.circle, size: 12, color: color),
          const SizedBox(width: 8),
          Text(
            rango,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              descripcion,
              style: TextStyle(fontSize: 12, color: Colors.grey[800]),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String urlImagen =
        'https://servidor-teledermatologia.onrender.com/${widget.caso['url_fotografia']}?token=${SessionManager.token}';
    double tdsActual = _calcularTDS();

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text('Caso #${widget.caso['id_caso']} - Dr. González'),
        backgroundColor: Colors.teal[800],
        foregroundColor: Colors.white,
      ),
      body: _enviando
          ? const Center(child: CircularProgressIndicator(color: Colors.teal))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. VISOR INTERACTIVO
                  const Text(
                    'Evaluación Macroscópica',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 300,
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: InteractiveViewer(
                        panEnabled: true,
                        minScale: 1.0,
                        maxScale: 6.0,
                        child: Image.network(
                          urlImagen,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              const Center(
                                child: Icon(
                                  Icons.broken_image,
                                  size: 60,
                                  color: Colors.white54,
                                ),
                              ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 2. REGLA ABCD DE STOLZ
                  Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.calculate, color: Colors.indigo[800]),
                              const SizedBox(width: 8),
                              Text(
                                'Regla ABCD de Stolz (TDS)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.indigo[900],
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),

                          _buildStolzSelector(
                            titulo: 'A - Asimetría',
                            subtitulo: 'Ejes de asimetría (0 a 2)',
                            valorActual: _asimetriaStolz,
                            opciones: [0, 1, 2],
                            onChanged: (val) =>
                                setState(() => _asimetriaStolz = val!),
                          ),
                          _buildStolzSelector(
                            titulo: 'B - Bordes',
                            subtitulo:
                                'Terminación abrupta en 8 segmentos (0 a 8)',
                            valorActual: _bordesStolz,
                            opciones: List.generate(9, (index) => index),
                            onChanged: (val) =>
                                setState(() => _bordesStolz = val!),
                          ),
                          _buildStolzSelector(
                            titulo: 'C - Colores',
                            subtitulo:
                                'Blanco, rojo, marrón claro, oscuro, gris, negro (1 a 6)',
                            valorActual: _coloresStolz,
                            opciones: [1, 2, 3, 4, 5, 6],
                            onChanged: (val) =>
                                setState(() => _coloresStolz = val!),
                          ),
                          _buildStolzSelector(
                            titulo: 'D - Diferentes Estructuras',
                            subtitulo:
                                'Red, áreas homogéneas, puntos, glóbulos, estrías (1 a 5)',
                            valorActual: _estructurasStolz,
                            opciones: [1, 2, 3, 4, 5],
                            onChanged: (val) =>
                                setState(() => _estructurasStolz = val!),
                          ),

                          // RESULTADO TDS EN TIEMPO REAL
                          Container(
                            margin: const EdgeInsets.only(top: 10, bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _colorTDS(tdsActual).withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _colorTDS(tdsActual),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Puntaje Total (TDS)',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                      Text(
                                        _interpretarTDS(tdsActual),
                                        style: TextStyle(
                                          color: _colorTDS(tdsActual),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  tdsActual.toStringAsFixed(2),
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: _colorTDS(tdsActual),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // NUEVA LEYENDA CLÍNICA
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Leyenda de Interpretación:',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                _buildLeyendaItem(
                                  Colors.green[700]!,
                                  '< 4.75',
                                  'Benigna',
                                ),
                                _buildLeyendaItem(
                                  Colors.orange[800]!,
                                  '4.75 - 5.45',
                                  'Sospechosa (Seguimiento / Biopsia)',
                                ),
                                _buildLeyendaItem(
                                  Colors.red[700]!,
                                  '> 5.45',
                                  'Altamente Sugestiva de Melanoma',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 3. RESOLUCIÓN FINAL
                  const Text(
                    'Resolución del Especialista',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    value: _nivelUrgencia,
                    decoration: InputDecoration(
                      labelText: 'Triaje Clínico (Prioridad)',
                      filled: true,
                      fillColor: _obtenerColorUrgencia().withOpacity(0.1),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      prefixIcon: Icon(
                        Icons.flag,
                        color: _obtenerColorUrgencia(),
                      ),
                    ),
                    items:
                        [
                              'Rojo (Alta Prioridad - Urgente)',
                              'Amarillo (Revisión Moderada)',
                              'Verde (Baja Prioridad)',
                            ]
                            .map(
                              (nivel) => DropdownMenuItem(
                                value: nivel,
                                child: Text(nivel),
                              ),
                            )
                            .toList(),
                    onChanged: (value) =>
                        setState(() => _nivelUrgencia = value!),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _diagnosticoController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Diagnóstico Presuntivo (Opcional)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      prefixIcon: const Icon(Icons.medical_services),
                    ),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _planManejoController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: 'Plan de Manejo / Indicaciones',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      prefixIcon: const Icon(Icons.receipt_long),
                    ),
                  ),
                  const SizedBox(height: 24),

                  ElevatedButton.icon(
                    onPressed: enviarEvaluacion,
                    icon: const Icon(Icons.send),
                    label: const Text(
                      'GUARDAR DIAGNÓSTICO',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.teal[800],
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
    );
  }
}
