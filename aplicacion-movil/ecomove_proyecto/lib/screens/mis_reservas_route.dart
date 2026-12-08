import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'qr_reserva_route.dart';

class MisReservasRoute extends StatefulWidget {
  @override
  _MisReservasRouteState createState() => _MisReservasRouteState();
}

class _MisReservasRouteState extends State<MisReservasRoute>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Timer? _uiTimer;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _uiTimer = Timer.periodic(const Duration(seconds: 15), (timer) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _uiTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  // Auto-cancelar reservas donde pasaron >= 10 min desde la hora de inicio
  Future<void> _autoCancelarVencidas(List<QueryDocumentSnapshot> reservas) async {
    final ahora = DateTime.now();
    for (var doc in reservas) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['estado'] != 'pendiente_desbloqueo') continue;
      
      final dynamic inicioRaw = data['fecha_hora_inicio'];
      if (inicioRaw == null) continue;
      
      final DateTime inicio = inicioRaw is Timestamp
          ? inicioRaw.toDate()
          : DateTime.parse(inicioRaw.toString());
      
      // Solo cancelar si ya pasaron >= 10 min desde la hora de inicio programada
      if (ahora.difference(inicio).inMinutes >= 10) {
        try {
          await doc.reference.update({'estado': 'cancelada'});
          final col = (data['empresa_id'] != null && data['empresa_id'].toString().isNotEmpty)
              ? 'vehiculos_empresa' : 'vehiculos';
          await FirebaseFirestore.instance.collection(col).doc(data['vehiculo_id']).update({
            'disponibles': FieldValue.increment(1),
          });
        } catch (e) {
          print('Error auto-cancelando: $e');
        }
      }
    }
  }

  Future<void> _cancelarReserva(
    String reservaId,
    String vehiculoId,
    String vehiculoNombre,
    String? empresaId,
  ) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar Reserva'),
        content: Text('¿Deseas cancelar la reserva de $vehiculoNombre?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await FirebaseFirestore.instance
                    .collection('reservas')
                    .doc(reservaId)
                    .update({'estado': 'cancelada'});

                final String coleccion = (empresaId != null && empresaId.isNotEmpty)
                    ? 'vehiculos_empresa'
                    : 'vehiculos';

                final vehiculoDoc = await FirebaseFirestore.instance
                    .collection(coleccion)
                    .doc(vehiculoId)
                    .get();

                if (vehiculoDoc.exists) {
                  int disponiblesActuales = vehiculoDoc['disponibles'] ?? 0;
                  await FirebaseFirestore.instance
                      .collection(coleccion)
                      .doc(vehiculoId)
                      .update({'disponibles': disponiblesActuales + 1});
                }

                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Reserva de $vehiculoNombre cancelada.')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error al cancelar: $e')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
  }

  // ¿Está dentro de la ventana de cancelación manual?
  bool _puedeCancelar(Map<String, dynamic> reserva) {
    final dynamic inicioRaw = reserva['fecha_hora_inicio'];
    if (inicioRaw == null) return false;
    final DateTime inicio = inicioRaw is Timestamp
        ? inicioRaw.toDate()
        : DateTime.parse(inicioRaw.toString());
    // Cancelable si aún no pasan 10 min desde el inicio
    final int minutosDesdeInicio = DateTime.now().difference(inicio).inMinutes;
    return minutosDesdeInicio < 10;
  }

  // Minutos restantes antes de la auto-cancelación
  int _minutosRestantes(Map<String, dynamic> reserva) {
    final dynamic inicioRaw = reserva['fecha_hora_inicio'];
    if (inicioRaw == null) return 0;
    final DateTime inicio = inicioRaw is Timestamp
        ? inicioRaw.toDate()
        : DateTime.parse(inicioRaw.toString());
    final int minutosDesdeInicio = DateTime.now().difference(inicio).inMinutes;
    if (minutosDesdeInicio < 0) return 10; // Aún no empieza
    return (10 - minutosDesdeInicio).clamp(0, 10);
  }

  void _verDetalleReserva(Map<String, dynamic> reserva) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final estado = reserva['estado'];
    final puedeCancelar = estado == 'pendiente_desbloqueo' && _puedeCancelar(reserva);
    final mins = _minutosRestantes(reserva);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: isDark ? Colors.grey.shade900 : Colors.white,
      builder: (context) => SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 60, height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey.shade600 : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    width: 50, height: 50,
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.electric_scooter, color: Colors.green, size: 30),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reserva['vehiculo_nombre'],
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        Text(
                          'Modelo X32',
                          style: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  _buildEstadoChip(estado, isDark),
                ],
              ),
              const SizedBox(height: 20),
              Divider(color: isDark ? Colors.grey.shade700 : Colors.grey.shade300),
              const SizedBox(height: 10),
              _buildDetalleRow('Inicio programado', reserva['fecha'] ?? 'Sin fecha', isDark),
              _buildDetalleRow('Tiempo', '${reserva['tiempo_minutos']} minutos', isDark),
              _buildDetalleRow('Ubicación', reserva['ubicacion'], isDark),
              _buildDetalleRow('Costo', '\$${reserva['costo_total']} COP', isDark),
              const SizedBox(height: 20),

              // Aviso de cancelación para pendientes
              if (estado == 'pendiente_desbloqueo') ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.timer, color: Colors.orange, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          puedeCancelar
                              ? 'Puedes cancelar manualmente. Se auto-cancelará en $mins min si no se escanea.'
                              : 'Esta reserva se cancelará automáticamente porque ya pasaron los 10 minutos.',
                          style: const TextStyle(fontSize: 12, color: Colors.orange),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => QrReservaRoute(
                            vehiculoNombre: reserva['vehiculo_nombre'],
                            codigo: reserva['codigo_qr'],
                            tiempoMinutos: reserva['tiempo_minutos'],
                            ubicacion: reserva['ubicacion'],
                            fecha: reserva['fecha'],
                            costoTotal: reserva['costo_total'],
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Ver Código QR'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],

              if (estado == 'pendiente_desbloqueo' && puedeCancelar)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _cancelarReserva(
                          reserva['id'],
                          reserva['vehiculo_id'],
                          reserva['vehiculo_nombre'],
                          reserva['empresa_id'],
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Cancelar Reserva'),
                    ),
                  ),
                ),

              if (estado == 'en_uso') ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.directions_bike, color: Colors.blue),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Viaje en curso. Cuando la empresa confirme la devolución verás el resumen final.',
                          style: TextStyle(fontSize: 12, color: Colors.blue),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetalleRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(label, style: TextStyle(fontSize: 14, color: isDark ? Colors.white54 : Colors.grey)),
          const Spacer(),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEstadoChip(String estado, bool isDark) {
    Color color;
    String texto;
    switch (estado) {
      case 'pendiente_desbloqueo':
        color = Colors.orange;
        texto = 'Pendiente';
        break;
      case 'en_uso':
        color = Colors.blue;
        texto = 'En uso';
        break;
      case 'completada':
        color = Colors.green;
        texto = 'Completada';
        break;
      case 'cancelada':
        color = Colors.red;
        texto = 'Cancelada';
        break;
      default:
        color = Colors.grey;
        texto = 'Desconocido';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(texto, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w500)),
    );
  }

  Widget _buildReservaCard(Map<String, dynamic> reserva, bool isDark) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      color: isDark ? Colors.grey.shade800 : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _verDetalleReserva(reserva),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 50, height: 50,
                  color: Colors.green.shade50,
                  child: const Icon(Icons.electric_scooter, color: Colors.green, size: 30),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reserva['vehiculo_nombre'],
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      reserva['fecha'],
                      style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              _buildEstadoChip(reserva['estado'], isDark),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (user == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(title: const Text('Mis Reservas'), backgroundColor: Colors.green),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              Text('Debes iniciar sesión para ver tus reservas',
                  style: TextStyle(color: isDark ? Colors.white70 : Colors.black87)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                child: const Text('Volver'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Mis Reservas'),
        backgroundColor: Colors.green,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Pendientes'),
            Tab(text: 'En uso'),
            Tab(text: 'Completadas'),
            Tab(text: 'Canceladas'),
          ],
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('reservas')
            .where('usuario_id', isEqualTo: user.uid)
            .orderBy('fecha_creacion', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.green));
          }

          final reservas = snapshot.data!.docs;
          
          // Auto-cancelar las vencidas sin bloquear la UI
          _autoCancelarVencidas(reservas);

          return TabBarView(
            controller: _tabController,
            children: [
              _buildTabContent(reservas, 'pendiente_desbloqueo', isDark),
              _buildTabContent(reservas, 'en_uso', isDark),
              _buildTabContent(reservas, 'completada', isDark),
              _buildTabContent(reservas, 'cancelada', isDark),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTabContent(List<QueryDocumentSnapshot> reservas, String estado, bool isDark) {
    final filtradas = reservas.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return data['estado'] == estado;
    }).toList();

    if (filtradas.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 64, color: isDark ? Colors.white54 : Colors.grey),
            const SizedBox(height: 16),
            Text(
              'No hay reservas',
              style: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: filtradas.length,
      itemBuilder: (context, index) {
        final doc = filtradas[index];
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return _buildReservaCard(data, isDark);
      },
    );
  }
}