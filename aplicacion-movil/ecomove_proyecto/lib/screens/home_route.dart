import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'first_route.dart';
import 'login_route.dart';
import 'perfil_route.dart';
import 'configuracion_route.dart';
import 'privacidad_route.dart';
import 'alquiler_route.dart';
import 'mis_reservas_route.dart';
import '../services/firestore_service.dart';
import 'solicitud_empresa_route.dart';
import 'empresa/empresa_dashboard_route.dart';
import '../modo_provider.dart';

class HomeRoute extends StatefulWidget {
  @override
  _HomeRouteState createState() => _HomeRouteState();
}

class _HomeRouteState extends State<HomeRoute> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _searchController = TextEditingController();
  
  GoogleMapController? _mapController;
  LatLng? _currentPosition;
  String _ubicacionTexto = "Obteniendo ubicación...";
  bool _isLoading = true;
  bool _mapReady = false;
  String _searchQuery = '';
  String _userRol = 'cliente';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      _filtrarVehiculos(_searchController.text);
    });
    _getCurrentLocation();
    _cargarRolUsuario();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _cargarRolUsuario() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();
      if (mounted) {
        setState(() {
          _userRol = userDoc.data()?['rol'] ?? 'cliente';
        });
      }
    }
  }

  void _filtrarVehiculos(String query) {
    setState(() {
      _searchQuery = query.toLowerCase();
    });
  }

  void _limpiarBusqueda() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
    });
    FocusScope.of(context).unfocus();
  }

  void _irAlAlquiler(Map<String, dynamic> vehiculo) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AlquilerRoute(
          id: vehiculo['id'],
          name: vehiculo['name'],
          imagePath: vehiculo['image'],
          pricePerMinute: vehiculo['price'],
          location: vehiculo['location'],
          battery: vehiculo['battery'],
          isEmpresa: vehiculo['is_empresa'] ?? false,
          empresaId: vehiculo['empresa_id'],
          nombreEmpresa: vehiculo['nombre_empresa'],
        ),
      ),
    );
  }

  void _irAMisReservas() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => MisReservasRoute()),
    );
  }

  void _showGpsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('GPS Desactivado'),
        content: const Text('Por favor activa el GPS para ver tu ubicación.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Geolocator.openLocationSettings();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Abrir Configuración'),
          ),
        ],
      ),
    );
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permiso Requerido'),
        content: const Text('Necesitamos acceso a tu ubicación para mostrarte vehículos cercanos.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _getCurrentLocation();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permiso Denegado'),
        content: const Text('El permiso de ubicación fue denegado permanentemente. Para usarlo, ve a Configuración.'),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Geolocator.openAppSettings();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Abrir Configuración'),
          ),
        ],
      ),
    );
  }

  Future<void> _getCurrentLocation() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showGpsDialog();
        if (mounted) {
          setState(() {
            _ubicacionTexto = "GPS desactivado";
            _isLoading = false;
          });
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showPermissionDialog();
          if (mounted) {
            setState(() {
              _ubicacionTexto = "Permiso denegado";
              _isLoading = false;
            });
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _showPermissionDeniedDialog();
        if (mounted) {
          setState(() {
            _ubicacionTexto = "Permiso denegado permanentemente";
            _isLoading = false;
          });
        }
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      
      if (mounted) {
        setState(() {
          _currentPosition = LatLng(position.latitude, position.longitude);
          _ubicacionTexto = "Lat: ${position.latitude.toStringAsFixed(4)}, Lng: ${position.longitude.toStringAsFixed(4)}";
        });
      }

      if (_mapReady && _mapController != null && _currentPosition != null) {
        _mapController!.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(
              target: _currentPosition!,
              zoom: 16,
            ),
          ),
        );
      }
    } catch (e) {
      print("Error obteniendo ubicación: $e");
      if (mounted) {
        setState(() {
          _ubicacionTexto = "Error al obtener ubicación";
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _centerOnUserLocation() {
    if (_currentPosition != null && _mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: _currentPosition!,
            zoom: 16,
          ),
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Centrando en tu ubicación'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  Stream<List<Map<String, dynamic>>> getTodosVehiculos() {
    final controller = StreamController<List<Map<String, dynamic>>>();
    
    List<Map<String, dynamic>> vehiculosNormales = [];
    List<Map<String, dynamic>> vehiculosEmpresa = [];
    
    _firestoreService.getVehiculos().listen((normales) {
      vehiculosNormales = normales;
      _emitirOrdenados(controller, vehiculosNormales, vehiculosEmpresa);
    });
    
    FirebaseFirestore.instance
        .collection('vehiculos_empresa')
        .where('estado', isEqualTo: 'disponible')
        .snapshots()
        .listen((snapshot) async {
          vehiculosEmpresa = [];
          for (var doc in snapshot.docs) {
            final data = doc.data();
            final empresaDoc = await FirebaseFirestore.instance
                .collection('usuarios')
                .doc(data['empresa_id'])
                .get();
            vehiculosEmpresa.add({
              'id': doc.id,
              'name': data['nombre'],
              'available': data['disponibles'],
              'image': data['imagen'] ?? 'assets/imagen/empresa_default.png',
              'price': data['precio_minuto'],
              'battery': data['bateria'] ?? 100,
              'location': data['ubicacion'],
              'latitud': data['latitud'],
              'longitud': data['longitud'],
              'is_empresa': true,
              'empresa_id': data['empresa_id'],
              'nombre_empresa': empresaDoc.data()?['nombre'] ?? 'Empresa',
            });
          }
          _emitirOrdenados(controller, vehiculosNormales, vehiculosEmpresa);
        });
    
    return controller.stream;
  }

  void _emitirOrdenados(
    StreamController<List<Map<String, dynamic>>> controller,
    List<Map<String, dynamic>> normales,
    List<Map<String, dynamic>> empresas,
  ) {
    final todos = [...normales, ...empresas];

    if (_currentPosition != null) {
      todos.sort((a, b) {
        final latA = (a['latitud'] as num?)?.toDouble() ?? 0;
        final lngA = (a['longitud'] as num?)?.toDouble() ?? 0;
        final latB = (b['latitud'] as num?)?.toDouble() ?? 0;
        final lngB = (b['longitud'] as num?)?.toDouble() ?? 0;

        final distA = Geolocator.distanceBetween(
          _currentPosition!.latitude, _currentPosition!.longitude, latA, lngA,
        );
        final distB = Geolocator.distanceBetween(
          _currentPosition!.latitude, _currentPosition!.longitude, latB, lngB,
        );

        return distA.compareTo(distB);
      });
    }

    controller.add(todos);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final modoProvider = Provider.of<ModoProvider>(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: isDark ? Colors.grey.shade900 : Colors.white,
        elevation: 0,
        centerTitle: true,  
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.green, size: 28),
          onPressed: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => FirstRoute()),
              (route) => false,
            );
          },
        ),
        title: Image.asset(
          'assets/imagen/icono.png',
          width: 180,
          height: 100,
          fit: BoxFit.contain,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Colors.green, size: 28),
            onPressed: _irAMisReservas,
            tooltip: 'Mis Reservas',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.menu, size: 28, color: Colors.green),
            color: isDark ? Colors.grey.shade800 : Colors.white,
            surfaceTintColor: isDark ? Colors.grey.shade800 : Colors.white,
            onSelected: (value) async {
              if (value == 'perfil') {
                Navigator.push(context, MaterialPageRoute(builder: (context) => PerfilRoute()));
              } else if (value == 'configuracion') {
                Navigator.push(context, MaterialPageRoute(builder: (context) => ConfiguracionRoute()));
              } else if (value == 'privacidad') {
                Navigator.push(context, MaterialPageRoute(builder: (context) => PrivacidadRoute()));
              } else if (value == 'ofrecer_vehiculos') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => SolicitudEmpresaRoute()),
                );
              } else if (value == 'modo_empresa') {
                modoProvider.setModo('empresa');
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => EmpresaDashboardRoute()),
                );
              } else if (value == 'cerrar_sesion') {
                await FirebaseAuth.instance.signOut();
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => LoginRoute()),
                  (route) => false,
                );
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'titulo',
                enabled: false,
                child: Text(
                  'Mi Cuenta',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'perfil',
                child: Row(
                  children: [
                    Icon(Icons.person, size: 20, color: Colors.green),
                    SizedBox(width: 12),
                    Text('Perfil'),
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
              if (_userRol == 'empresa')
                const PopupMenuItem(
                  value: 'modo_empresa',
                  child: Row(
                    children: [
                      Icon(Icons.business_center, size: 20, color: Colors.orange),
                      SizedBox(width: 12),
                      Text('Modo Empresa'),
                    ],
                  ),
                )
              else
                const PopupMenuItem(
                  value: 'ofrecer_vehiculos',
                  child: Row(
                    children: [
                      Icon(Icons.business_center, size: 20, color: Colors.green),
                      SizedBox(width: 12),
                      Text('Ofrecer mis Vehículos'),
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
          Stack(
            children: [
              SizedBox(
                height: 250,
                child: _isLoading
                    ? Container(
                        width: double.infinity,
                        height: 250,
                        color: Colors.green.shade50,
                        child: const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircularProgressIndicator(color: Colors.green),
                              SizedBox(height: 8),
                              Text('Cargando mapa...', style: TextStyle(color: Colors.green)),
                            ],
                          ),
                        ),
                      )
                    : GoogleMap(
                        onMapCreated: (controller) {
                          _mapController = controller;
                          _mapReady = true;
                          if (_currentPosition != null) {
                            _mapController!.animateCamera(
                              CameraUpdate.newCameraPosition(
                                CameraPosition(
                                  target: _currentPosition!,
                                  zoom: 16,
                                ),
                              ),
                            );
                          }
                        },
                        initialCameraPosition: _currentPosition != null
                            ? CameraPosition(
                                target: _currentPosition!,
                                zoom: 16,
                              )
                            : const CameraPosition(
                                target: LatLng(7.1193, -73.1227),
                                zoom: 15,
                              ),
                        myLocationEnabled: true,
                        myLocationButtonEnabled: false,
                        zoomControlsEnabled: true,
                        compassEnabled: true,
                      ),
              ),
              Positioned(
                bottom: 16,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey.shade800 : Colors.white,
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
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.location_on, size: 20, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Ubicación Actual',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            Text(
                              _ubicacionTexto,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: _centerOnUserLocation,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.my_location, size: 20, color: Colors.green),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
              decoration: InputDecoration(
                hintText: 'Buscar vehículo...',
                hintStyle: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
                prefixIcon: const Icon(Icons.search, color: Colors.green),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.grey),
                        onPressed: _limpiarBusqueda,
                      )
                    : null,
                filled: true,
                fillColor: isDark ? Colors.grey.shade800 : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.green, width: 2),
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Vehículos cercanos',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                StreamBuilder<List<Map<String, dynamic>>>(
                  stream: getTodosVehiculos(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Text('0 resultados', style: TextStyle(fontSize: 12));
                    final count = snapshot.data!.length;
                    return Text(
                      '$count resultados',
                      style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey),
                    );
                  },
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 12),
          
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: getTodosVehiculos(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator(color: Colors.green));
                }
                
                final todosVehiculos = snapshot.data!;
                
                final vehiculosFiltrados = _searchQuery.isEmpty
                    ? todosVehiculos
                    : todosVehiculos.where((vehiculo) {
                        return vehiculo['name'].toLowerCase().contains(_searchQuery);
                      }).toList();
                
                if (vehiculosFiltrados.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 64, color: isDark ? Colors.white54 : Colors.grey.shade400),
                        const SizedBox(height: 16),
                        Text(
                          'No se encontraron vehículos',
                          style: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade600),
                        ),
                      ],
                    ),
                  );
                }
                
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: vehiculosFiltrados.length,
                  itemBuilder: (context, index) {
                    final vehiculo = vehiculosFiltrados[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildVehicleCard(context, vehiculo: vehiculo, isDark: isDark),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // 👈 DISEÑO DE LA TARJETA ARREGLADO
  Widget _buildVehicleCard(BuildContext context, {
    required Map<String, dynamic> vehiculo,
    required bool isDark,
  }) {
    final bool disponible = vehiculo['available'] > 0;
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade800 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.grey.shade700 : Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withOpacity(0.3) : Colors.grey.shade100,
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 👈 IMAGEN MÁS GRANDE Y CON BORDE DEFINIDO
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: vehiculo['image'].toString().startsWith('http')
                ? Image.network(
                    vehiculo['image'],
                    width: 80, height: 80, fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return _buildPlaceholderImage(isDark);
                    },
                  )
                : Image.asset(
                    vehiculo['image'],
                    width: 80, height: 80, fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return _buildPlaceholderImage(isDark);
                    },
                  ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        vehiculo['name'] ?? 'Sin nombre',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
                        maxLines: 2, overflow: TextOverflow.ellipsis, // Permitir 2 líneas para nombres largos
                      ),
                    ),
                    if (vehiculo['is_empresa'] == true)
                      Container(
                        margin: const EdgeInsets.only(left: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(4)),
                        child: const Text('Empresa', style: TextStyle(fontSize: 10, color: Colors.white)),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(disponible ? Icons.check_circle : Icons.cancel, size: 14, color: disponible ? Colors.green : Colors.red),
                    const SizedBox(width: 4),
                    Text(
                      'Disponibles: ${vehiculo['available']}',
                      style: TextStyle(fontSize: 13, color: disponible ? Colors.green : Colors.red, fontWeight: disponible ? FontWeight.normal : FontWeight.bold),
                    ),
                  ],
                ),
                if (vehiculo['is_empresa'] == true && vehiculo['nombre_empresa'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        Icon(Icons.business, size: 14, color: isDark ? Colors.white54 : Colors.grey),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Dueño: ${vehiculo['nombre_empresa']}',
                            style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey),
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: disponible ? () => _irAlAlquiler(vehiculo) : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: disponible ? Colors.green : (isDark ? Colors.grey.shade700 : Colors.grey.shade400),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              'Ver',
              style: TextStyle(color: disponible ? Colors.white : (isDark ? Colors.white54 : Colors.grey.shade600)),
            ),
          ),
        ],
      ),
    );
  }

  // 👈 WIDGET REUTILIZABLE PARA EL PLACEHOLDER (Logo de EcoMove)
  Widget _buildPlaceholderImage(bool isDark) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: isDark ? Colors.green.shade900 : Colors.green.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Image.asset(
          'assets/imagen/icono.png', // Tu logo
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}