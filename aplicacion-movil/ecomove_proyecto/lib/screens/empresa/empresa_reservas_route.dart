import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/alquiler_service.dart';

class EmpresaReservasRoute extends StatefulWidget {
  final String empresaId;
  
  const EmpresaReservasRoute({Key? key, required this.empresaId}) : super(key: key);

  @override
  _EmpresaReservasRouteState createState() => _EmpresaReservasRouteState();
}

class _EmpresaReservasRouteState extends State<EmpresaReservasRoute> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AlquilerService _alquilerService = AlquilerService();
  Timer? _uiTimer;

  @override
  void initState() {
    super.initState();
    _verificarReservasExpiradas();
    _uiTimer = Timer.periodic(const Duration(seconds: 15), (timer) {
      if (mounted) setState(() {});
      _verificarReservasExpiradas();
    });
  }

  @override
  void dispose() {
    _uiTimer?.cancel();
    super.dispose();
  }

  Future<void> _verificarReservasExpiradas() async {
    try {
      final ahora = DateTime.now();
      final snapshot = await _firestore
          .collection('reservas')
          .where('empresa_id', isEqualTo: widget.empresaId)
          .where('estado', isEqualTo: 'pendiente_desbloqueo')
          .get();

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final dynamic inicioRaw = data['fecha_hora_inicio'];
        if (inicioRaw == null) continue;
        
        final DateTime inicio = inicioRaw is Timestamp
            ? inicioRaw.toDate()
            : DateTime.parse(inicioRaw.toString());
            
        if (ahora.difference(inicio).inMinutes >= 10) {
          await doc.reference.update({'estado': 'cancelada'});
          
          final col = (data['empresa_id'] != null && data['empresa_id'].toString().isNotEmpty)
              ? 'vehiculos_empresa' : 'vehiculos';
          try {
            await _firestore.collection(col).doc(data['vehiculo_id']).update({
              'disponibles': FieldValue.increment(1),
            });
          } catch (e) {
            print('No se pudo devolver stock: $e');
          }
        }
      }
    } catch (e) {
      print('Error verificando expiradas: $e');
    }
  }

  Future<void> _confirmarDevolucion(Map<String, dynamic> reserva) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Devolución'),
        content: Text(
          '¿El vehículo ${reserva['vehiculo_nombre']} ha sido devuelto a la sucursal?\n\n'
          'El sistema calculará el tiempo real y aplicará los recargos si corresponde.'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            child: const Text('Sí, confirmar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      try {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(child: CircularProgressIndicator()),
        );

        Timestamp inicioTimestamp = reserva['hora_inicio'];
        DateTime horaInicio = inicioTimestamp.toDate();

        final resultado = await _alquilerService.finalizarAlquiler(
          reservaId: reserva['id'],
          vehiculoId: reserva['vehiculo_id'],
          empresaId: reserva['empresa_id'],
          horaInicio: horaInicio,
          tiempoContratadoMinutos: reserva['tiempo_minutos'] ?? 0,
          tarifaBase: reserva['tarifa_base'] ?? 0,
          porcentajeRecargo: reserva['porcentaje_recargo'] ?? 0,
        );

        Navigator.pop(context);
        _mostrarResumenDevolucion(resultado);
      } catch (e) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al confirmar devolución: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _mostrarResumenDevolucion(Map<String, dynamic> resultado) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Devolución Exitosa'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tiempo real: ${resultado['tiempoRealMinutos']} minutos'),
            const SizedBox(height: 8),
            if (resultado['horasExtra'] > 0) ...[
              Text('Horas extra: ${resultado['horasExtra']}'),
              Text('Recargo aplicado: ${resultado['recargaoAplicado']}%'),
              const Divider(),
            ] else ...[
              const Text('Sin recargos por retraso.'),
              const Divider(),
            ],
            Text(
              'Costo Final: \$${resultado['costoFinal']} COP',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return DefaultTabController(
      length: 4,
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: const TabBar(
              labelColor: Colors.green,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.green,
              isScrollable: true,
              tabs: [
                Tab(text: 'Pendientes'),
                Tab(text: 'En uso'),
                Tab(text: 'Completadas'),
                Tab(text: 'Canceladas'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildReservasList('pendiente_desbloqueo', isDark),
                _buildReservasList('en_uso', isDark),
                _buildReservasList('completada', isDark),
                _buildReservasList('cancelada', isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReservasList(String estado, bool isDark) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('reservas')
          .where('empresa_id', isEqualTo: widget.empresaId)
          .where('estado', isEqualTo: estado)
          .orderBy('fecha_creacion', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.green));
        }

        final reservas = snapshot.data!.docs;

        if (reservas.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.history, size: 64, color: isDark ? Colors.white54 : Colors.grey),
                const SizedBox(height: 16),
                Text(
                  estado == 'pendiente_desbloqueo'
                      ? 'No hay reservas pendientes'
                      : estado == 'en_uso'
                          ? 'No hay vehículos en uso'
                          : 'No hay reservas',
                  style: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: reservas.length,
          itemBuilder: (context, index) {
            final doc = reservas[index];
            final data = doc.data() as Map<String, dynamic>;
            data['id'] = doc.id;
            
            return FutureBuilder<DocumentSnapshot>(
              future: _firestore.collection('usuarios').doc(data['usuario_id']).get(),
              builder: (context, userSnapshot) {
                String clienteNombre = 'Cliente';
                if (userSnapshot.hasData && userSnapshot.data!.exists) {
                  clienteNombre = userSnapshot.data!.get('nombre') ?? 'Cliente';
                }
                data['cliente_nombre'] = clienteNombre;
                return _buildReservaCard(data, isDark);
              },
            );
          },
        );
      },
    );
  }

  Widget _buildReservaCard(Map<String, dynamic> data, bool isDark) {
    final estado = data['estado'];
    Color estadoColor;
    String estadoTexto;
    
    switch (estado) {
      case 'pendiente_desbloqueo':
        estadoColor = Colors.orange;
        estadoTexto = 'Pendiente';
        break;
      case 'en_uso':
        estadoColor = Colors.blue;
        estadoTexto = 'En Uso';
        break;
      case 'completada':
        estadoColor = Colors.green;
        estadoTexto = 'Completada';
        break;
      case 'cancelada':
        estadoColor = Colors.red;
        estadoTexto = 'Cancelada';
        break;
      default:
        estadoColor = Colors.grey;
        estadoTexto = 'Desconocido';
    }
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isDark ? Colors.grey.shade800 : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: estadoColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.electric_scooter, color: estadoColor, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['vehiculo_nombre'] ?? 'Vehículo',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      Text(
                        'Cliente: ${data['cliente_nombre'] ?? 'Cargando...'}',
                        style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: estadoColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: estadoColor),
                  ),
                  child: Text(
                    estadoTexto,
                    style: TextStyle(fontSize: 12, color: estadoColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(color: isDark ? Colors.grey.shade700 : Colors.grey.shade300),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '📅 ${data['fecha'] ?? 'Sin fecha'}',
                    style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey),
                  ),
                ),
                Expanded(
                  child: Text(
                    '⏱️ ${data['tiempo_minutos'] ?? 0} min',
                    style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey),
                  ),
                ),
                Expanded(
                  child: Text(
                    '💰 \$${data['costo_total'] ?? 0}',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green),
                  ),
                ),
              ],
            ),
            
            if (estado == 'en_uso') ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _confirmarDevolucion(data),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Confirmar Devolución'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}