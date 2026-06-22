import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'pantalla_detalle.dart';
import 'pantalla_auth_paciente.dart';

class PantallaPrincipalMedico extends StatefulWidget {
  const PantallaPrincipalMedico({super.key});

  @override
  State<PantallaPrincipalMedico> createState() =>
      _PantallaPrincipalMedicoState();
}

class _PantallaPrincipalMedicoState extends State<PantallaPrincipalMedico> {
  List _todosLosCasos = [];
  List _casosFiltrados = [];
  bool _cargando = true;

  // Estados de filtro: 'todos', 'pendiente', 'evaluado'
  String _filtroEstado = 'todos';

  // Métricas en tiempo real
  int _totalCasos = 0;
  int _casosPendientes = 0;
  int _urgenciasRojas = 0;

  @override
  void initState() {
    super.initState();
    _obtenerCasosClinicos();
  }

  Future<void> _obtenerCasosClinicos() async {
    setState(() {
      _cargando = true;
    });
    try {
      var url = Uri.parse(
        'https://servidor-teledermatologia.onrender.com/casos',
      );
      var response = await http.get(url);

      if (response.statusCode == 200) {
        List datos = json.decode(response.body);
        setState(() {
          _todosLosCasos = datos;
          _calcularMetricas(datos);
          _aplicarFiltro(_filtroEstado);
          _cargando = false;
        });
      } else {
        throw Exception('Error del servidor');
      }
    } catch (e) {
      setState(() {
        _cargando = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al actualizar panel: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _calcularMetricas(List casos) {
    _totalCasos = casos.length;
    _casosPendientes = casos.where((c) => c['estado'] == 'pendiente').length;

    // Contamos cuántos casos evaluados o presuntivos tienen nivel de urgencia Rojo
    _urgenciasRojas = casos
        .where(
          (c) =>
              c['nivel_urgencia'].toString().contains('Rojo') ||
              (c['sintomas'].toString().contains('⚠️') &&
                  c['estado'] == 'pendiente'),
        )
        .length;
  }

  void _aplicarFiltro(String estado) {
    setState(() {
      _filtroEstado = estado;
      if (estado == 'todos') {
        _casosFiltrados = _todosLosCasos;
      } else {
        _casosFiltrados = _todosLosCasos
            .where((c) => c['estado'] == estado)
            .toList();
      }
    });
  }

  Color _obtenerColorPrioridad(String? nivelUrgencia, String estado) {
    if (estado == 'pendiente') return Colors.orange[400]!;
    if (nivelUrgencia != null && nivelUrgencia.contains('Rojo'))
      return Colors.red[600]!;
    if (nivelUrgencia != null && nivelUrgencia.contains('Amarillo'))
      return Colors.amber[700]!;
    return Colors.green[600]!;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Panel de Teleconsulta Dermatológica'),
        backgroundColor: Colors.teal[800],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _obtenerCasosClinicos,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const PantallaAuthPaciente(),
                ),
              );
            },
          ),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator(color: Colors.teal))
          : RefreshIndicator(
              onRefresh: _obtenerCasosClinicos,
              color: Colors.teal,
              child: Column(
                children: [
                  // 1. SECCIÓN DE MÉTRICAS RÁPIDAS (DASHBOARD)
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        _buildTarjetaMetrica(
                          'Total Casos',
                          _totalCasos.toString(),
                          Colors.teal[700]!,
                        ),
                        const SizedBox(width: 10),
                        _buildTarjetaMetrica(
                          'Pendientes',
                          _casosPendientes.toString(),
                          Colors.orange[700]!,
                        ),
                        const SizedBox(width: 10),
                        _buildTarjetaMetrica(
                          'Alertas Rojas',
                          _urgenciasRojas.toString(),
                          Colors.red[700]!,
                          esCritico: _urgenciasRojas > 0,
                        ),
                      ],
                    ),
                  ),

                  // 2. FILTROS DE ESTADO (CHIPS)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Row(
                      children: [
                        _buildFilterChip('Todos', 'todos'),
                        const SizedBox(width: 8),
                        _buildFilterChip('Pendientes ⏳', 'pendiente'),
                        const SizedBox(width: 8),
                        _buildFilterChip('Evaluados ✅', 'evaluado'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 3. LISTADO DE TARJETAS CLÍNICAS ENRIQUECIDAS
                  Expanded(
                    child: _casosFiltrados.isEmpty
                        ? Center(
                            child: Text(
                              'No hay casos en esta categoría de filtro.',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 15,
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                              vertical: 8.0,
                            ),
                            itemCount: _casosFiltrados.length,
                            itemBuilder: (context, index) {
                              var caso = _casosFiltrados[index];
                              String estado = caso['estado'] ?? 'pendiente';
                              String nivelUrgencia =
                                  caso['nivel_urgencia'] ??
                                  'Verde (Baja Prioridad)';
                              Color colorBorde = _obtenerColorPrioridad(
                                nivelUrgencia,
                                estado,
                              );

                              // Token seguro para renderizar la miniatura
                              String urlFoto =
                                  'https://servidor-teledermatologia.onrender.com/${caso['url_fotografia']}?token=${SessionManager.token}';

                              return Card(
                                margin: const EdgeInsets.only(bottom: 14.0),
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Container(
                                  // Línea vertical izquierda de color para triaje inmediato
                                  decoration: BoxDecoration(
                                    border: Border(
                                      left: BorderSide(
                                        color: colorBorde,
                                        width: 6,
                                      ),
                                    ),
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.all(12.0),
                                    leading: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        urlFoto,
                                        width: 55,
                                        height: 55,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, e, s) =>
                                            Container(
                                              width: 55,
                                              height: 55,
                                              color: Colors.grey[200],
                                              child: const Icon(
                                                Icons.broken_image,
                                                color: Colors.grey,
                                                size: 20,
                                              ),
                                            ),
                                      ),
                                    ),
                                    title: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.between,
                                      children: [
                                        Text(
                                          'Caso Clínico #${caso['id_caso']}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: estado == 'evaluado'
                                                ? Colors.teal[50]
                                                : Colors.orange[50],
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Text(
                                            estado.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: estado == 'evaluado'
                                                  ? Colors.teal[700]
                                                  : Colors.orange[800],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    subtitle: Padding(
                                      padding: const EdgeInsets.only(top: 6.0),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Evolución: ${caso['tiempo_evolucion'] ?? 'No indicado'}',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: Colors.black87,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            estado == 'evaluado'
                                                ? 'Triaje: $nivelUrgencia'
                                                : 'Esperando diagnóstico presuntivo...',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: estado == 'evaluado'
                                                  ? colorBorde
                                                  : Colors.grey[600],
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    trailing: const Icon(
                                      Icons.arrow_forward_ios,
                                      size: 16,
                                      color: Colors.grey,
                                    ),
                                    onTap: () async {
                                      // Al regresar de la pantalla detalle, actualizamos la bandeja por si se evaluó el caso
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              PantallaDetalle(caso: caso),
                                        ),
                                      );
                                      _obtenerCasosClinicos();
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
    );
  }

  // Widget para construir los indicadores de la parte superior
  Widget _buildTarjetaMetrica(
    String titulo,
    String valor,
    Color color, {
    bool esCritico = false,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: esCritico ? Colors.red[50] : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: esCritico ? Colors.red[300]! : Colors.grey[200]!,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              valor,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget para los botones de filtrado (Chips)
  Widget _buildFilterChip(String texto, String estadoTarget) {
    bool seleccionado = _filtroEstado == estadoTarget;
    return ChoiceChip(
      label: Text(texto),
      selected: seleccionado,
      selectedColor: Colors.teal[800],
      textColor: seleccionado ? Colors.white : Colors.black87,
      labelStyle: TextStyle(
        color: seleccionado ? Colors.white : Colors.black87,
        fontWeight: seleccionado ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (bool selected) {
        if (selected) _aplicarFiltro(estadoTarget);
      },
    );
  }
}
