import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'agregar_vehiculo_route.dart';
import 'editar_vehiculo_route.dart';
import 'empresa_reservas_route.dart';
import 'seguimiento_vehiculos_route.dart';
import 'escanear_qr_empresa_route.dart';
import 'estadisticas_empresa_route.dart';
import 'horarios_empresa_route.dart';
import 'gestionar_sucursales_route.dart';
import 'configuracion_tarifas_route.dart';
import '../home_route.dart';
import '../../modo_provider.dart';
import '../../theme_provider.dart';
import '../perfil_route.dart';
import '../configuracion_route.dart';
import '../privacidad_route.dart';

class EmpresaDashboardRoute extends StatefulWidget {
  @override
  _EmpresaDashboardRouteState createState() => _EmpresaDashboardRouteState();
}

class _EmpresaDashboardRouteState extends State<EmpresaDashboardRoute> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  int _selectedIndex = 0;
  String _empresaId = '';
  String? _empresaNombre;
  String? _empresaEmail;

  @override
  void initState() {
    super.initState();
    _empresaId = _auth.currentUser?.uid ?? '';
    _cargarInfoEmpresa();
  }

  Future<void> _cargarInfoEmpresa() async {
    final user = _auth.currentUser;
    if (user != null) {
      final userDoc = await _firestore.collection('usuarios').doc(user.uid).get();
      setState(() {
        _empresaNombre = userDoc.data()?['nombre'] ?? 'Empresa';
        _empresaEmail = user.email;
      });
    }
  }

  void _cerrarSesion() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar Sesión'),
        content: const Text('¿Estás seguro de que quieres cerrar sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _auth.signOut();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => HomeRoute()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Cerrar Sesión'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeProvider = Provider.of<ThemeProvider>(context);
    final modoProvider = Provider.of<ModoProvider>(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Mi Empresa'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.menu, color: Colors.white, size: 28),
            color: isDark ? Colors.grey.shade800 : Colors.white,
            surfaceTintColor: isDark ? Colors.grey.shade800 : Colors.white,
            onSelected: (value) async {
              if (value == 'seguimiento') {
                Navigator.push(context, MaterialPageRoute(builder: (context) => SeguimientoVehiculosRoute()));
              } else if (value == 'escanear_qr') {
                Navigator.push(context, MaterialPageRoute(builder: (context) => EscanearQrEmpresaRoute()));
              } else if (value == 'estadisticas') {
                Navigator.push(context, MaterialPageRoute(builder: (context) => EstadisticasEmpresaRoute()));
              } else if (value == 'horarios') {
                Navigator.push(context, MaterialPageRoute(builder: (context) => HorariosEmpresaRoute()));
              } else if (value == 'sucursales') {
                Navigator.push(context, MaterialPageRoute(builder: (context) => GestionarSucursalesRoute()));
              } else if (value == 'tarifas') {
                Navigator.push(context, MaterialPageRoute(builder: (context) => ConfiguracionTarifasRoute()));
              } else if (value == 'modo_cliente') {
                modoProvider.setModo('cliente');
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => HomeRoute()));
              } else if (value == 'perfil') {
                Navigator.push(context, MaterialPageRoute(builder: (context) => PerfilRoute()));
              } else if (value == 'configuracion') {
                Navigator.push(context, MaterialPageRoute(builder: (context) => ConfiguracionRoute()));
              } else if (value == 'privacidad') {
                Navigator.push(context, MaterialPageRoute(builder: (context) => PrivacidadRoute()));
              } else if (value == 'modo_oscuro') {
                themeProvider.toggleTheme();
              } else if (value == 'cerrar_sesion') {
                _cerrarSesion();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'titulo',
                enabled: false,
                child: Text('Mi Empresa', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'info',
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: Colors.green.withOpacity(0.2),
                          child: const Icon(Icons.business, color: Colors.green, size: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_empresaNombre ?? 'Empresa', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                              Text(_empresaEmail ?? 'empresa@email.com', style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'seguimiento',
                child: Row(children: [Icon(Icons.location_on, size: 20, color: Colors.blue), SizedBox(width: 12), Text('Seguimiento de vehículos')]),
              ),
              const PopupMenuItem(
                value: 'escanear_qr',
                child: Row(children: [Icon(Icons.qr_code_scanner, size: 20, color: Colors.purple), SizedBox(width: 12), Text('Desbloquear vehículo (QR)')]),
              ),
              const PopupMenuItem(
                value: 'estadisticas',
                child: Row(children: [Icon(Icons.trending_up, size: 20, color: Colors.purple), SizedBox(width: 12), Text('Estadísticas')]),
              ),
              const PopupMenuItem(
                value: 'horarios',
                child: Row(children: [Icon(Icons.schedule, size: 20, color: Colors.teal), SizedBox(width: 12), Text('Horarios de Atención')]),
              ),
              const PopupMenuItem(
                value: 'sucursales',
                child: Row(children: [Icon(Icons.store, size: 20, color: Colors.green), SizedBox(width: 12), Text('Mis Sucursales')]),
              ),
              const PopupMenuItem(
                value: 'tarifas',
                child: Row(children: [Icon(Icons.attach_money, size: 20, color: Colors.green), SizedBox(width: 12), Text('Configuración de Tarifas')]),
              ),
              const PopupMenuItem(
                value: 'modo_cliente',
                child: Row(children: [Icon(Icons.person, size: 20, color: Colors.orange), SizedBox(width: 12), Text('Modo Cliente')]),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'perfil',
                child: Row(children: [Icon(Icons.person, size: 20, color: Colors.green), SizedBox(width: 12), Text('Mi Perfil')]),
              ),
              const PopupMenuItem(
                value: 'configuracion',
                child: Row(children: [Icon(Icons.settings, size: 20, color: Colors.green), SizedBox(width: 12), Text('Configuración')]),
              ),
              const PopupMenuItem(
                value: 'privacidad',
                child: Row(children: [Icon(Icons.privacy_tip, size: 20, color: Colors.green), SizedBox(width: 12), Text('Política de Privacidad')]),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'modo_oscuro',
                child: Row(
                  children: [
                    Icon(isDark ? Icons.light_mode : Icons.dark_mode, size: 20, color: Colors.orange),
                    const SizedBox(width: 12),
                    Text(isDark ? 'Modo Claro' : 'Modo Oscuro'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'cerrar_sesion',
                child: Row(children: [Icon(Icons.logout, size: 20, color: Colors.red), SizedBox(width: 12), Text('Cerrar Sesión', style: TextStyle(color: Colors.red))]),
              ),
            ],
          ),
        ],
      ),
      body: _empresaId.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Colors.green, Colors.greenAccent], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 2))],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.business, color: Colors.white, size: 32),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('¡Bienvenido, $_empresaNombre!', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text('Panel de control de tu negocio', style: TextStyle(color: Colors.white.withOpacity(0.9))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _buildStatCard('Vehículos', 'assets/imagen/icono.png', _getTotalVehiculos(), Colors.blue, isDark),
                      const SizedBox(width: 12),
                      _buildStatCard('Activos', Icons.history, _getAlquileresActivos(), Colors.orange, isDark),
                      const SizedBox(width: 12),
                      _buildStatCard('Ingresos', Icons.attach_money, _getIngresosTotales(), Colors.green, isDark),
                    ],
                  ),
                ),

                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      const Icon(Icons.receipt_long, color: Colors.green, size: 20),
                      const SizedBox(width: 8),
                      Text('Gestión de tu negocio', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _buildTab('Mis Vehículos', 0, isDark),
                      const SizedBox(width: 16),
                      _buildTab('Alquileres', 1, isDark),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: _selectedIndex == 0
                      ? _buildVehiculosList(isDark)
                      : EmpresaReservasRoute(empresaId: _empresaId),
                ),
              ],
            ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => AgregarVehiculoRoute(empresaId: _empresaId)),
                );
                if (result == true) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Vehículo agregado exitosamente')));
                }
              },
              backgroundColor: Colors.green,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
    );
  }

  Widget _buildStatCard(String title, dynamic icon, Stream<dynamic> valueStream, Color color, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? Colors.grey.shade800 : Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 1))],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: icon is String
                  ? Image.asset(icon, width: 20, height: 20, fit: BoxFit.contain)
                  : Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            StreamBuilder(
              stream: valueStream,
              builder: (context, snapshot) {
                dynamic value = snapshot.data ?? 0;
                String displayValue = value.toString();
                if (title == 'Ingresos' && value is int) displayValue = '\$$value';
                return Text(displayValue, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold));
              },
            ),
            const SizedBox(height: 4),
            Text(title, style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : Colors.grey), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Stream<int> _getTotalVehiculos() {
    return _firestore.collection('vehiculos_empresa').where('empresa_id', isEqualTo: _empresaId).snapshots().map((snapshot) => snapshot.docs.length);
  }

  Stream<int> _getAlquileresActivos() {
    return _firestore.collection('reservas').where('empresa_id', isEqualTo: _empresaId).where('estado', isEqualTo: 'en_uso').snapshots().map((snapshot) => snapshot.docs.length);
  }

  Stream<int> _getIngresosTotales() {
    return _firestore.collection('reservas').where('empresa_id', isEqualTo: _empresaId).where('estado', isEqualTo: 'completada').snapshots().map((snapshot) {
      int total = 0;
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        if (data['costo_total'] != null) total += data['costo_total'] as int;
      }
      return total;
    });
  }

  Widget _buildTab(String title, int index, bool isDark) {
    final isSelected = _selectedIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedIndex = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: isSelected ? Colors.green : (isDark ? Colors.grey.shade700 : Colors.grey.shade300), width: 2)),
          ),
          child: Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: isSelected ? Colors.green : (isDark ? Colors.white54 : Colors.grey))),
        ),
      ),
    );
  }

  Widget _buildVehiculosList(bool isDark) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('vehiculos_empresa').where('empresa_id', isEqualTo: _empresaId).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.green));
        final vehiculos = snapshot.data!.docs;
        if (vehiculos.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/imagen/icono.png', width: 80, height: 80, fit: BoxFit.contain),
                const SizedBox(height: 16),
                Text('No tienes vehículos registrados', style: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade600)),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => AgregarVehiculoRoute(empresaId: _empresaId))),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                  child: const Text('➕ Agregar vehículo'),
                ),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: vehiculos.length,
          itemBuilder: (context, index) {
            final doc = vehiculos[index];
            final data = doc.data() as Map<String, dynamic>;
            return _buildVehiculoCard(doc.id, data, isDark);
          },
        );
      },
    );
  }

  Widget _buildVehiculoCard(String id, Map<String, dynamic> data, bool isDark) {
    final bool disponible = (data['disponibles'] ?? 0) > 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isDark ? Colors.grey.shade800 : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: data['imagen'] != null && data['imagen'].toString().startsWith('http')
                  ? Image.network(data['imagen'], width: 60, height: 60, fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        width: 60, height: 60,
                        decoration: BoxDecoration(color: Colors.green.shade100, borderRadius: BorderRadius.circular(10)),
                        child: Padding(padding: const EdgeInsets.all(8.0), child: Image.asset('assets/imagen/icono.png', fit: BoxFit.contain)),
                      ),
                    )
                  : Container(
                      width: 60, height: 60,
                      decoration: BoxDecoration(color: Colors.green.shade100, borderRadius: BorderRadius.circular(10)),
                      child: Padding(padding: const EdgeInsets.all(8.0), child: Image.asset('assets/imagen/icono.png', fit: BoxFit.contain)),
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(data['nombre'] ?? 'Sin nombre', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                  const SizedBox(height: 4),
                  Text('\$${data['precio_minuto']} COP/min', style: const TextStyle(fontSize: 14, color: Colors.green, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(disponible ? Icons.check_circle : Icons.cancel, size: 14, color: disponible ? Colors.green : Colors.red),
                      const SizedBox(width: 4),
                      Text('Disponibles: ${data['disponibles'] ?? 0}', style: TextStyle(fontSize: 12, color: disponible ? Colors.green : Colors.red)),
                      const SizedBox(width: 12),
                      Icon(Icons.battery_full, size: 14, color: isDark ? Colors.white54 : Colors.grey),
                      const SizedBox(width: 4),
                      Text('${data['bateria'] ?? 100}%', style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  onPressed: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => EditarVehiculoRoute(vehiculoId: id, empresaId: _empresaId, datosActuales: data)),
                    );
                    if (result == true) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Vehículo actualizado')));
                    }
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _confirmarEliminacion(id, data['nombre']),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 👈 CAMBIO: Eliminación lógica si hay reservas
  void _confirmarEliminacion(String vehiculoId, String nombre) {
    showDialog(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? Colors.grey.shade800 : Colors.white,
          title: const Text('Eliminar vehículo'),
          content: Text('¿Estás seguro de eliminar "$nombre"?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                try {
                  final reservas = await _firestore.collection('reservas').where('vehiculo_id', isEqualTo: vehiculoId).limit(1).get();
                  if (reservas.docs.isNotEmpty) {
                    await _firestore.collection('vehiculos_empresa').doc(vehiculoId).update({
                      'estado': 'inactivo',
                      'disponibles': 0,
                    });
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('⚠️ "$nombre" tenía reservas. Se marcó como inactivo.')));
                  } else {
                    await _firestore.collection('vehiculos_empresa').doc(vehiculoId).delete();
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ "$nombre" eliminado')));
                  }
                  Navigator.pop(context);
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );
  }
}