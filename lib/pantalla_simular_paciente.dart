import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io';
import 'pantalla_auth_paciente.dart';
import 'pantalla_historial_paciente.dart';
import 'nube_clinica_service.dart'; // <-- NUEVA IMPORTACIÓN DE AWS S3

class PantallaSimularPaciente extends StatefulWidget {
  const PantallaSimularPaciente({super.key});

  @override
  State<PantallaSimularPaciente> createState() =>
      _PantallaSimularPacienteState();
}

class _PantallaSimularPacienteState extends State<PantallaSimularPaciente> {
  XFile? _imagen;
  final picker = ImagePicker();
  bool _enviando = false;

  // Variables para los menús desplegables
  String? _ubicacionSeleccionada;
  final List<String> _opcionesUbicacion = [
    'Cabeza o Rostro',
    'Cuello',
    'Espalda',
    'Pecho o Abdomen',
    'Brazo o Mano',
    'Pierna o Pie',
    'Zona Genital',
    'Otro',
  ];

  final _sintomasController = TextEditingController();
  final _tiempoEvolucionController = TextEditingController();
  String _signosAlarma = 'Ninguno';

  void _mostrarGuiaFotografica(ImageSource origen) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Row(
            children: [
              Icon(Icons.camera_alt, color: Colors.blue[800], size: 28),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Guía Fotográfica Clínica',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Para un diagnóstico preciso, tu fotografía debe cumplir con estas 3 reglas de oro:',
                style: TextStyle(color: Colors.black87, fontSize: 14),
              ),
              const SizedBox(height: 20),
              _buildInstruccion(
                Icons.wb_sunny,
                '1. Buena Iluminación',
                'Usa luz natural. Evita el flash directo para no alterar los colores de la lesión.',
              ),
              const SizedBox(height: 15),
              _buildInstruccion(
                Icons.center_focus_strong,
                '2. Enfoque Claro',
                'Toca la pantalla de tu celular para enfocar la mancha antes de tomar la foto.',
              ),
              const SizedBox(height: 15),
              _buildInstruccion(
                Icons.straighten,
                '3. Referencia de Tamaño',
                'Coloca una regla o una moneda justo al lado de la lesión para calcular su diámetro real.',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Cancelar',
                style: TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue[800],
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                Navigator.pop(context);
                _seleccionarImagen(origen);
              },
              child: const Text('Entendido, abrir cámara'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInstruccion(IconData icono, String titulo, String descripcion) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, color: Colors.blue[600], size: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                descripcion,
                style: TextStyle(color: Colors.grey[700], fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _seleccionarImagen(ImageSource origen) async {
    final pickedFile = await picker.pickImage(source: origen, imageQuality: 85);
    if (pickedFile != null) {
      setState(() {
        _imagen = pickedFile;
      });
    }
  }

  // --- NUEVA FUNCIÓN OPTIMIZADA PARA AWS S3 ---
  Future<void> enviarCasoClinico() async {
    if (_imagen == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor captura la imagen de la lesión.'),
        ),
      );
      return;
    }

    if (_ubicacionSeleccionada == null ||
        _tiempoEvolucionController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Completa los campos obligatorios.')),
      );
      return;
    }

    setState(() {
      _enviando = true;
    });

    try {
      // 1. Tomamos el archivo físico del celular
      File fotoClinica = File(_imagen!.path);

      // 2. Usamos el nuevo puente encriptado hacia AWS S3
      String? archivoSubido = await NubeClinicaService.guardarFotografia(
        fotoClinica,
      );

      if (archivoSubido != null) {
        // ÉXITO: La foto ya está en la bóveda de Amazon
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Fotografía clínica asegurada en la nube con éxito',
              ),
              backgroundColor: Colors.green,
            ),
          );
          // Redirigir al historial del paciente
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const PantallaHistorialPaciente(),
            ),
          );
        }
      } else {
        throw Exception('El servidor de Amazon rechazó la conexión.');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error de conexión: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 6),
          ),
        );
      }
    } finally {
      setState(() {
        _enviando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Reportar Nueva Lesión'),
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
      ),
      body: _enviando
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GestureDetector(
                    onTap: () => _mostrarGuiaFotografica(ImageSource.camera),
                    child: Container(
                      height: 220,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: Colors.blue[200]!,
                          width: 2,
                          style: BorderStyle.solid,
                        ),
                      ),
                      child: _imagen == null
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_a_photo,
                                  size: 60,
                                  color: Colors.blue[400],
                                ),
                                const SizedBox(height: 15),
                                const Text(
                                  'Toca aquí para capturar la fotografía',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(13),
                              child: kIsWeb
                                  ? Image.network(
                                      _imagen!.path,
                                      fit: BoxFit.cover,
                                    )
                                  : Image.file(
                                      File(_imagen!.path),
                                      fit: BoxFit.cover,
                                    ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 15),

                  TextButton.icon(
                    onPressed: () =>
                        _mostrarGuiaFotografica(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('O subir imagen desde la galería'),
                  ),

                  const Divider(height: 40, thickness: 1.5),

                  const Text(
                    'Datos Clínicos',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 15),

                  DropdownButtonFormField<String>(
                    value: _ubicacionSeleccionada,
                    decoration: const InputDecoration(
                      labelText: 'Ubicación anatómica',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(
                        Icons.accessibility_new,
                        color: Colors.blue,
                      ),
                    ),
                    hint: const Text('Selecciona la zona del cuerpo'),
                    items: _opcionesUbicacion.map((ubicacion) {
                      return DropdownMenuItem(
                        value: ubicacion,
                        child: Text(ubicacion),
                      );
                    }).toList(),
                    onChanged: (value) =>
                        setState(() => _ubicacionSeleccionada = value),
                  ),
                  const SizedBox(height: 15),

                  TextFormField(
                    controller: _tiempoEvolucionController,
                    decoration: const InputDecoration(
                      labelText: 'Tiempo de evolución (Ej. 3 semanas, 6 meses)',
                      prefixIcon: Icon(Icons.access_time),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 15),

                  TextFormField(
                    controller: _sintomasController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText:
                          'Describe la evolución (¿Creció? ¿Cambió de color?)',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),

                  DropdownButtonFormField<String>(
                    value: _signosAlarma,
                    decoration: const InputDecoration(
                      labelText: 'Signos de Alarma (Opcional)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.orange,
                      ),
                    ),
                    items:
                        [
                              'Ninguno',
                              'Sangrado',
                              'Picazón intensa',
                              'Dolor',
                              'Costra que no sana',
                            ]
                            .map(
                              (signo) => DropdownMenuItem(
                                value: signo,
                                child: Text(signo),
                              ),
                            )
                            .toList(),
                    onChanged: (value) =>
                        setState(() => _signosAlarma = value!),
                  ),

                  const SizedBox(height: 30),

                  ElevatedButton(
                    onPressed: enviarCasoClinico,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.blue[800],
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'ENVIAR PARA EVALUACIÓN MÉDICA',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
