import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'pantalla_simular_paciente.dart';
import 'pantalla_login.dart';

// ========================================================
// CONTENEDOR GLOBAL DE SESIÓN (LA LLAVE DE LA BÓVEDA)
// ========================================================
class SessionManager {
  static String token = "";
}

class PantallaAuthPaciente extends StatefulWidget {
  const PantallaAuthPaciente({super.key});

  @override
  State<PantallaAuthPaciente> createState() => _PantallaAuthPacienteState();
}

class _PantallaAuthPacienteState extends State<PantallaAuthPaciente> {
  final _formKey = GlobalKey<FormState>();
  bool _esLogin = true;
  bool _cargando = false;

  final _nombreController = TextEditingController();
  final _correoController = TextEditingController();
  final _contrasenaController = TextEditingController();

  Future<void> _enviarFormulario() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _cargando = true;
    });

    try {
      if (_esLogin) {
        // AQUÍ SE ACTUALIZÓ AL NUEVO DOMINIO
        var url = Uri.parse('https://api.dermadelta.com/login');
        var response = await http.post(
          url,
          headers: {"Content-Type": "application/json"},
          body: json.encode({
            "correo": _correoController.text.trim(),
            "contrasena": _contrasenaController.text,
          }),
        );

        if (response.statusCode == 200) {
          var data = json.decode(response.body);

          // NUEVO: Guardamos el token de acceso en nuestro contenedor global antes de avanzar
          SessionManager.token = data['access_token'];

          String rolUsuario = data['usuario']['rol'];

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Bienvenido, ${data['usuario']['nombre']}'),
                backgroundColor: Colors.green,
              ),
            );

            if (rolUsuario == 'medico') {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const PantallaLogin()),
              );
            } else {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const PantallaSimularPaciente(),
                ),
              );
            }
          }
        } else {
          throw Exception('Correo o contraseña incorrectos');
        }
      } else {
        // AQUÍ SE ACTUALIZÓ AL NUEVO DOMINIO
        var url = Uri.parse('https://api.dermadelta.com/registro/paciente');
        var response = await http.post(
          url,
          headers: {"Content-Type": "application/json"},
          body: json.encode({
            "nombre_completo": _nombreController.text.trim(),
            "correo": _correoController.text.trim(),
            "contrasena": _contrasenaController.text,
          }),
        );

        if (response.statusCode == 200) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Cuenta creada con éxito. Por favor, inicia sesión.',
                ),
                backgroundColor: Colors.teal,
              ),
            );
            setState(() {
              _esLogin = true;
              _contrasenaController.clear();
            });
          }
        } else {
          var errorData = json.decode(response.body);
          throw Exception(errorData['detail'] ?? 'Error al registrar');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Portal del Paciente'),
        backgroundColor: Colors.teal[700],
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.health_and_safety,
                      size: 60,
                      color: Colors.teal[700],
                    ),
                    const SizedBox(height: 15),
                    Text(
                      _esLogin
                          ? 'Iniciar Sesión'
                          : 'Registro de Paciente Nuevo',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 25),

                    if (!_esLogin) ...[
                      TextFormField(
                        controller: _nombreController,
                        decoration: const InputDecoration(
                          labelText: 'Nombre Completo',
                          prefixIcon: Icon(Icons.person),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            value!.isEmpty ? 'Requerido' : null,
                      ),
                      const SizedBox(height: 15),
                    ],

                    TextFormField(
                      controller: _correoController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Correo Electrónico',
                        prefixIcon: Icon(Icons.email),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          value!.isEmpty || !value.contains('@')
                          ? 'Correo inválido'
                          : null,
                    ),
                    const SizedBox(height: 15),

                    TextFormField(
                      controller: _contrasenaController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Contraseña segura',
                        prefixIcon: Icon(Icons.lock),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          value!.length < 6 ? 'Mínimo 6 caracteres' : null,
                    ),
                    const SizedBox(height: 25),

                    _cargando
                        ? const CircularProgressIndicator(color: Colors.teal)
                        : ElevatedButton(
                            onPressed: _enviarFormulario,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal[700],
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              _esLogin
                                  ? 'Ingresar a Teleconsulta'
                                  : 'Crear Cuenta Segura',
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                    const SizedBox(height: 15),

                    TextButton(
                      onPressed: () {
                        setState(() {
                          _esLogin = !_esLogin;
                          _formKey.currentState?.reset();
                        });
                      },
                      child: Text(
                        _esLogin
                            ? '¿No tienes cuenta? Regístrate aquí'
                            : '¿Ya tienes cuenta? Inicia sesión',
                        style: TextStyle(
                          color: Colors.teal[800],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
