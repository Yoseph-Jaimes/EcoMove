import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart'; // 👈 Nueva librería
import '../../theme_provider.dart';
import '../login_route.dart';
import '../perfil_route.dart';
import '../configuracion_route.dart';
import '../privacidad_route.dart';

class AdminDashboardRoute extends StatefulWidget {
  @override
  _AdminDashboardRouteState createState() => _AdminDashboardRouteState();
}

class _AdminDashboardRouteState extends State<AdminDashboardRoute> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  int _selectedIndex = 0;
  String? _adminNombre;
  String? _adminEmail;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _cargarAdminInfo();
  }

  Future<void> _cargarAdminInfo() async {
    final user = _auth.currentUser;
    if (user != null) {
      final userDoc = await _firestore.collection('usuarios').doc(user.uid).get();
      setState(() {
        _adminNombre = userDoc.data()?['nombre'] ?? 'Administrador';
        _adminEmail = user.email ?? 'admin@ecomove.com';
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
                MaterialPageRoute(builder: (context) => LoginRoute()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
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

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Panel Administrador'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.menu, color: Colors.white, size: 28),
            color: isDark ? Colors.grey.shade800 : Colors.white,
            surfaceTintColor: isDark ? Colors.grey.shade800 : Colors.white,
            onSelected: (value) async {
              if (value == 'perfil') {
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
                child: Text(
                  'Administrador',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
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
                          child: const Icon(Icons.admin_panel_settings, color: Colors.green, size: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _adminNombre ?? 'Administrador',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                              ),
                              Text(
                                _adminEmail ?? 'admin@ecomove.com',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? Colors.white54 : Colors.grey,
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
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'perfil',
                child: Row(
                  children: [
                    Icon(Icons.person, size: 20, color: Colors.green),
                    SizedBox(width: 12),
                    Text('Mi Perfil'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'configuracion',
                child: Row(
                  children: [
                    Icon(Icons.settings, size: 20, color: Colors.green),
                    SizedBox(width: 12),
                    Text('Configuración'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'privacidad',
                child: Row(
                  children: [
                    Icon(Icons.privacy_tip, size: 20, color: Colors.green),
                    SizedBox(width: 12),
                    Text('Política de Privacidad'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'modo_oscuro',
                child: Row(
                  children: [
                    Icon(
                      isDark ? Icons.light_mode : Icons.dark_mode,
                      size: 20,
                      color: Colors.orange,
                    ),
                    const SizedBox(width: 12),
                    Text(isDark ? 'Modo Claro' : 'Modo Oscuro'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'cerrar_sesion',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 20, color: Colors.red),
                    SizedBox(width: 12),
                    Text('Cerrar Sesión', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.green, Colors.greenAccent],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.admin_panel_settings, color: Colors.white, size: 32),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '¡Bienvenido, $_adminNombre!',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Panel de control de administración',
                        style: TextStyle(color: Colors.white.withOpacity(0.9)),
                      ),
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
                _buildStatCard(
                  'Usuarios',
                  Icons.people,
                  _getTotalUsuarios(),
                  Colors.blue,
                  isDark,
                ),
                const SizedBox(width: 12),
                _buildStatCard(
                  'Empresas',
                  Icons.business,
                  _getTotalEmpresas(),
                  Colors.orange,
                  isDark,
                ),
                const SizedBox(width: 12),
                _buildStatCard(
                  'Vehículos',
                  Icons.electric_scooter,
                  _getTotalVehiculos(),
                  Colors.purple,
                  isDark,
                ),
                const SizedBox(width: 12),
                _buildStatCard(
                  'Alquileres',
                  Icons.history,
                  _getTotalAlquileres(),
                  Colors.teal,
                  isDark,
                ),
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
                Text(
                  'Gestión de la plataforma',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildTab('Solicitudes', 0, isDark),
                const SizedBox(width: 16),
                _buildTab('Usuarios', 1, isDark),
                const SizedBox(width: 16),
                _buildTab('Empresas', 2, isDark),
                const SizedBox(width: 16),
                _buildTab('Alquileres', 3, isDark),
              ],
            ),
          ),

          const SizedBox(height: 16),

          Expanded(
            child: _selectedIndex == 0
                ? _buildSolicitudesList(isDark)
                : _selectedIndex == 1
                    ? _buildUsuariosList(isDark)
                    : _selectedIndex == 2
                        ? _buildEmpresasList(isDark)
                        : _buildAlquileresList(isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, IconData icon, Stream<int> countStream, Color color, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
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
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            StreamBuilder<int>(
              stream: countStream,
              builder: (context, snapshot) {
                final count = snapshot.data ?? 0;
                return Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                );
              },
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.white54 : Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Stream<int> _getTotalUsuarios() {
    return _firestore.collection('usuarios').snapshots().map((snapshot) => snapshot.docs.length);
  }

  Stream<int> _getTotalEmpresas() {
    return _firestore.collection('usuarios').where('rol', isEqualTo: 'empresa').snapshots().map((snapshot) => snapshot.docs.length);
  }

  Stream<int> _getTotalVehiculos() {
    return _firestore.collection('vehiculos_empresa').snapshots().map((snapshot) => snapshot.docs.length);
  }

  Stream<int> _getTotalAlquileres() {
    return _firestore.collection('reservas').snapshots().map((snapshot) => snapshot.docs.length);
  }

  Widget _buildTab(String title, int index, bool isDark) {
    final isSelected = _selectedIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedIndex = index;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected
                    ? Colors.green
                    : (isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                width: 2,
              ),
            ),
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected
                  ? Colors.green
                  : (isDark ? Colors.white54 : Colors.grey),
            ),
          ),
        ),
      ),
    );
  }

  // ==================== SOLICITUDES ====================
  Widget _buildSolicitudesList(bool isDark) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('solicitudes_empresa')
          .where('estado', isEqualTo: 'pendiente')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.green));
        }

        final solicitudes = snapshot.data!.docs;

        if (solicitudes.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, size: 80, color: isDark ? Colors.white54 : Colors.grey.shade400),
                const SizedBox(height: 16),
                Text(
                  'No hay solicitudes pendientes',
                  style: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade600),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: solicitudes.length,
          itemBuilder: (context, index) {
            final doc = solicitudes[index];
            final data = doc.data() as Map<String, dynamic>;
            return _buildSolicitudCard(doc.id, data, isDark);
          },
        );
      },
    );
  }

  Widget _buildSolicitudCard(String id, Map<String, dynamic> data, bool isDark) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isDark ? Colors.grey.shade800 : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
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
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.business, color: Colors.green, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['nombre_empresa'] ?? 'Sin nombre',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      Text(
                        'NIT: ${data['nit'] ?? 'N/A'}',
                        style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange),
                  ),
                  child: const Text(
                    'Pendiente',
                    style: TextStyle(fontSize: 12, color: Colors.orange),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(color: isDark ? Colors.grey.shade700 : Colors.grey.shade300),
            const SizedBox(height: 8),
            _buildInfoRow(Icons.email, 'Email', data['email'] ?? 'N/A', isDark),
            _buildInfoRow(Icons.phone, 'Teléfono', data['telefono'] ?? 'N/A', isDark),
            _buildInfoRow(Icons.location_on, 'Dirección', data['direccion'] ?? 'N/A', isDark),
            const SizedBox(height: 12),
            
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      _mostrarDocumentos(data['documento_identidad'], data['camara_comercio']);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.blue,
                      side: const BorderSide(color: Colors.blue),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    child: const Text(
                      'Ver Docs',
                      style: TextStyle(fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _aprobarSolicitud(id, data['usuario_id']),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    child: const Text(
                      'Aprobar',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _rechazarSolicitud(id),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    child: const Text(
                      'Rechazar',
                      style: TextStyle(fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==================== USUARIOS CON BÚSQUEDA ====================
  Widget _buildUsuariosList(bool isDark) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            onChanged: (value) {
              setState(() {
                _searchQuery = value.toLowerCase();
              });
            },
            style: TextStyle(color: isDark ? Colors.white : Colors.black87),
            decoration: InputDecoration(
              hintText: 'Buscar usuario por nombre o email...',
              hintStyle: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
              prefixIcon: const Icon(Icons.search, color: Colors.green),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: isDark ? Colors.grey.shade800 : Colors.white,
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('usuarios').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: Colors.green));
              }

              var usuarios = snapshot.data!.docs;

              if (_searchQuery.isNotEmpty) {
                usuarios = usuarios.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final nombre = data['nombre']?.toLowerCase() ?? '';
                  final email = data['email']?.toLowerCase() ?? '';
                  return nombre.contains(_searchQuery) || email.contains(_searchQuery);
                }).toList();
              }

              if (usuarios.isEmpty) {
                return Center(
                  child: Text(
                    'No hay usuarios registrados',
                    style: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: usuarios.length,
                itemBuilder: (context, index) {
                  final doc = usuarios[index];
                  final data = doc.data() as Map<String, dynamic>;
                  return _buildUsuarioCard(doc.id, data, isDark);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildUsuarioCard(String id, Map<String, dynamic> data, bool isDark) {
    String rol = data['rol'] ?? 'cliente';
    Color rolColor = rol == 'empresa' ? Colors.green : (rol == 'admin' ? Colors.purple : Colors.blue);
    String rolTexto = rol == 'empresa' ? 'Empresa' : (rol == 'admin' ? 'Admin' : 'Cliente');
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isDark ? Colors.grey.shade800 : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: rolColor.withOpacity(0.1),
                  child: Icon(Icons.person, color: rolColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['nombre'] ?? 'Sin nombre',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      Text(
                        data['email'] ?? 'Sin email',
                        style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: rolColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: rolColor),
                  ),
                  child: Text(
                    rolTexto,
                    style: TextStyle(fontSize: 12, color: rolColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // 👈 FASE A: Lógica de botones modificada
            if (rol != 'admin')
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: rol == 'cliente'
                    ? Text(
                        'Los usuarios solo pueden convertirse en empresa aprobando una solicitud en la pestaña "Solicitudes".',
                        style: TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: isDark ? Colors.white54 : Colors.grey,
                        ),
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _confirmarQuitarEmpresa(id, data['nombre'] ?? 'este usuario'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.orange,
                                side: const BorderSide(color: Colors.orange),
                              ),
                              child: const Text('Quitar Empresa'),
                            ),
                          ),
                        ],
                      ),
              ),
          ],
        ),
      ),
    );
  }

  // ==================== EMPRESAS ====================
  Widget _buildEmpresasList(bool isDark) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('usuarios')
          .where('rol', isEqualTo: 'empresa')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.green));
        }

        final empresas = snapshot.data!.docs;

        if (empresas.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.business, size: 80, color: isDark ? Colors.white54 : Colors.grey.shade400),
                const SizedBox(height: 16),
                Text(
                  'No hay empresas registradas',
                  style: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade600),
                ),
                const SizedBox(height: 8),
                Text(
                  'Las empresas aparecerán aquí después de aprobar sus solicitudes',
                  style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : Colors.grey.shade500),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: empresas.length,
          itemBuilder: (context, index) {
            final doc = empresas[index];
            final data = doc.data() as Map<String, dynamic>;
            return _buildEmpresaCard(doc.id, data, isDark);
          },
        );
      },
    );
  }

  Widget _buildEmpresaCard(String id, Map<String, dynamic> data, bool isDark) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isDark ? Colors.grey.shade800 : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.business, color: Colors.green, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data['nombre'] ?? 'Sin nombre',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  Text(
                    data['email'] ?? 'Sin email',
                    style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey),
                  ),
                ],
              ),
            ),
            StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('vehiculos_empresa')
                  .where('empresa_id', isEqualTo: id)
                  .snapshots(),
              builder: (context, snapshot) {
                int vehiculos = snapshot.data?.docs.length ?? 0;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$vehiculos vehículos',
                    style: const TextStyle(fontSize: 12, color: Colors.green),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ==================== ALQUILERES ====================
  Widget _buildAlquileresList(bool isDark) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('reservas')
          .orderBy('fecha_creacion', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.green));
        }

        final alquileres = snapshot.data!.docs;

        if (alquileres.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.history, size: 80, color: isDark ? Colors.white54 : Colors.grey.shade400),
                const SizedBox(height: 16),
                Text(
                  'No hay alquileres registrados',
                  style: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade600),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: alquileres.length,
          itemBuilder: (context, index) {
            final doc = alquileres[index];
            final data = doc.data() as Map<String, dynamic>;
            return _buildAlquilerCard(data, isDark);
          },
        );
      },
    );
  }

  Widget _buildAlquilerCard(Map<String, dynamic> data, bool isDark) {
    String estado = data['estado'] ?? 'activa';
    Color estadoColor = estado == 'activa' 
        ? Colors.green 
        : (estado == 'completada' ? Colors.blue : Colors.red);
    String estadoTexto = estado == 'activa' 
        ? 'Activa' 
        : (estado == 'completada' ? 'Completada' : 'Cancelada');
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isDark ? Colors.grey.shade800 : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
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
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      Text(
                        data['fecha'] ?? 'Sin fecha',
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
            _buildInfoRow(Icons.access_time, 'Tiempo', '${data['tiempo_minutos'] ?? 0} minutos', isDark),
            _buildInfoRow(Icons.attach_money, 'Costo', '\$${data['costo_total'] ?? 0} COP', isDark),
            if (data['ubicacion'] != null)
              _buildInfoRow(Icons.location_on, 'Ubicación', data['ubicacion'], isDark),
          ],
        ),
      ),
    );
  }

  // ==================== FUNCIONES AUXILIARES ====================
  Widget _buildInfoRow(IconData icon, String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: isDark ? Colors.white54 : Colors.grey),
          const SizedBox(width: 8),
          Text(
            '$label:',
            style: TextStyle(fontSize: 13, color: isDark ? Colors.white54 : Colors.grey),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontSize: 13, color: isDark ? Colors.white : Colors.black87),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  void _mostrarDocumentos(String? docIdentidad, String? camaraComercio) {
    showDialog(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? Colors.grey.shade800 : Colors.white,
          title: const Text('Documentos de la empresa'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (docIdentidad != null && docIdentidad.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.description, color: Colors.blue),
                  title: const Text('Documento de Identidad'),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () async {
                    final Uri url = Uri.parse(docIdentidad);
                    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('No se pudo abrir el documento')),
                      );
                    }
                  },
                ),
              if (camaraComercio != null && camaraComercio.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.description, color: Colors.green),
                  title: const Text('Cámara de Comercio'),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () async {
                    final Uri url = Uri.parse(camaraComercio);
                    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('No se pudo abrir el documento')),
                      );
                    }
                  },
                ),
              if ((docIdentidad == null || docIdentidad.isEmpty) && 
                  (camaraComercio == null || camaraComercio.isEmpty))
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('No se adjuntaron documentos en esta solicitud.'),
                )
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _aprobarSolicitud(String solicitudId, String usuarioId) async {
  try {
    final solicitudDoc = await _firestore.collection('solicitudes_empresa').doc(solicitudId).get();
    final solicitudData = solicitudDoc.data() as Map<String, dynamic>;

    await _firestore.collection('solicitudes_empresa').doc(solicitudId).update({
      'estado': 'aprobado',
    });
    
    await _firestore.collection('usuarios').doc(usuarioId).update({
      'rol': 'empresa',
    });

    // 👈 NUEVO: Crear documento en la colección `empresas`
    await _firestore.collection('empresas').doc(usuarioId).set({
      'id_usuario': usuarioId,
      'nombre': solicitudData['nombre_empresa'],
      'nit': solicitudData['nit'],
      'email': solicitudData['email'],
      'telefono': solicitudData['telefono'],
      'direccion': solicitudData['direccion'],
      'documento_identidad': solicitudData['documento_identidad'],
      'camara_comercio': solicitudData['camara_comercio'],
      'fecha_aprobacion': FieldValue.serverTimestamp(),
      'tarifa_base': 500,
      'porcentaje_recargo': 20,
      'estado': 'activa',
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✅ Solicitud aprobada. Empresa creada.')),
    );
    
    setState(() {});
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
  }
}

  Future<void> _rechazarSolicitud(String solicitudId) async {
    try {
      await _firestore.collection('solicitudes_empresa').doc(solicitudId).update({
        'estado': 'rechazado',
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Solicitud rechazada')),
      );
      
      setState(() {});
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  // 👈 FASE A: Método de confirmación para Quitar Empresa
  Future<void> _confirmarQuitarEmpresa(String usuarioId, String nombre) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quitar rol de empresa'),
        content: Text('¿Deseas quitar el rol de empresa a $nombre? Su cuenta volverá a ser de cliente.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      await _cambiarRol(usuarioId, 'cliente');
    }
  }

  Future<void> _cambiarRol(String usuarioId, String nuevoRol) async {
  try {
    await _firestore.collection('usuarios').doc(usuarioId).update({
      'rol': nuevoRol,
    });

    // 👈 Si se quita el rol empresa, marcar la empresa como inactiva
    if (nuevoRol == 'cliente') {
      await _firestore.collection('empresas').doc(usuarioId).update({
        'estado': 'inactiva',
      });
    }
    
    String mensaje = nuevoRol == 'empresa' 
        ? '✅ Usuario ahora es empresa' 
        : '✅ Rol cambiado a cliente';
    
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje)));
    setState(() {});
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
  }
}
}