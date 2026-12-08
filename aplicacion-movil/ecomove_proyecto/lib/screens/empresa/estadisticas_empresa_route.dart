import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EstadisticasEmpresaRoute extends StatefulWidget {
  @override
  _EstadisticasEmpresaRouteState createState() => _EstadisticasEmpresaRouteState();
}

class _EstadisticasEmpresaRouteState extends State<EstadisticasEmpresaRoute> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  bool _isLoading = true;
  int _totalIngresos = 0;
  int _totalAlquileres = 0;
  double _tasaOcupacion = 0;
  int _ingresoPromedio = 0;
  int _totalVehiculos = 0;

  @override
  void initState() {
    super.initState();
    _cargarEstadisticas();
  }

  Future<void> _cargarEstadisticas() async {
  final empresaId = _auth.currentUser?.uid;
  if (empresaId == null) return;

  setState(() {
    _isLoading = true;
  });

  try {
    // Cargar vehículos
    final vehiculosSnapshot = await _firestore
        .collection('vehiculos_empresa')
        .where('empresa_id', isEqualTo: empresaId)
        .get();
    
    _totalVehiculos = vehiculosSnapshot.docs.length;
    
    int totalCapacidad = 0;
    for (var doc in vehiculosSnapshot.docs) {
      final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      int disponibles = 0;
      if (data['disponibles'] != null) {
        disponibles = data['disponibles'];
      }
      totalCapacidad = totalCapacidad + disponibles;
    }

    // Cargar reservas completadas
    final reservasSnapshot = await _firestore
        .collection('reservas')
        .where('empresa_id', isEqualTo: empresaId)
        .where('estado', isEqualTo: 'completada')
        .get();

    int ingresos = 0;
    for (var doc in reservasSnapshot.docs) {
      final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      int costo = 0;
      if (data['costo_total'] != null) {
        costo = data['costo_total'];
      }
      ingresos = ingresos + costo;
    }

    _totalAlquileres = reservasSnapshot.docs.length;
    _totalIngresos = ingresos;
    
    if (totalCapacidad > 0) {
      _tasaOcupacion = ( _totalAlquileres / totalCapacidad) * 100;
    } else {
      _tasaOcupacion = 0;
    }
    
    if (_totalAlquileres > 0) {
      _ingresoPromedio = ingresos ~/ _totalAlquileres;
    } else {
      _ingresoPromedio = 0;
    }

    setState(() {
      _isLoading = false;
    });
  } catch (e) {
    setState(() {
      _isLoading = false;
    });
    print('Error cargando estadísticas: $e');
  }
}

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Estadísticas'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _cargarEstadisticas,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.green))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Colors.green, Colors.greenAccent],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                children: [
                                  const Text(
                                    'Vehículos',
                                    style: TextStyle(color: Colors.white, fontSize: 12),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$_totalVehiculos',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                children: [
                                  const Text(
                                    'Alquileres',
                                    style: TextStyle(color: Colors.white, fontSize: 12),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$_totalAlquileres',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                children: [
                                  const Text(
                                    'Ingresos',
                                    style: TextStyle(color: Colors.white, fontSize: 12),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '\$$_totalIngresos',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  Text(
                    'Indicadores de Rendimiento',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),

                  _buildIndicatorCard(
                    'Tasa de Ocupación',
                    '${_tasaOcupacion.toStringAsFixed(1)}%',
                    _tasaOcupacion / 100,
                    Colors.orange,
                    isDark,
                  ),

                  const SizedBox(height: 12),

                  _buildIndicatorCard(
                    'Ingreso Promedio por Alquiler',
                    '\$$_ingresoPromedio',
                    0,
                    Colors.purple,
                    isDark,
                    showProgress: false,
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildIndicatorCard(
    String title,
    String value,
    double progress,
    Color color,
    bool isDark, {
    bool showProgress = true,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade800 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.white54 : Colors.grey,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          if (showProgress) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              backgroundColor: isDark ? Colors.grey.shade700 : Colors.grey.shade300,
              color: color,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ],
      ),
    );
  }
}