import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

class SeguimientoVehiculosRoute extends StatefulWidget {
  @override
  _SeguimientoVehiculosRouteState createState() => _SeguimientoVehiculosRouteState();
}

class _SeguimientoVehiculosRouteState extends State<SeguimientoVehiculosRoute> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  final Map<String, Polyline> _polylines = {};
  bool _isLoading = true;
  LatLng? _currentPosition;
  List<Map<String, dynamic>> _vehiculosEnUso = [];
  
  Timer? _uiTimer;
  final Map<String, StreamSubscription> _recorridoSubs = {};

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _cargarVehiculosEnUso();
    _uiTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _uiTimer?.cancel();
    for (final sub in _recorridoSubs.values) {
      sub.cancel();
    }
    _recorridoSubs.clear();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _cargarVehiculosEnUso() {
    final empresaId = _auth.currentUser?.uid;
    if (empresaId == null) return;

    _firestore
        .collection('reservas')
        .where('empresa_id', isEqualTo: empresaId)
        .where('estado', whereIn: ['en_uso', 'activa'])
        .snapshots()
        .listen((snapshot) {
          _vehiculosEnUso = [];
          for (var doc in snapshot.docs) {
            final data = doc.data();
            if (data['latitud_actual'] != null && data['longitud_actual'] != null) {
              _vehiculosEnUso.add({
                'id': doc.id,
                'vehiculo_nombre': data['vehiculo_nombre'],
                'latitud_actual': data['latitud_actual'],
                'longitud_actual': data['longitud_actual'],
                'ultima_actualizacion': data['ultima_actualizacion_ubicacion'],
              });
              _escucharRecorrido(doc.id);
            }
          }
          _actualizarMapa();
        });
  }

  void _escucharRecorrido(String reservaId) {
    if (_recorridoSubs.containsKey(reservaId)) return;
    
    _recorridoSubs[reservaId] = _firestore
        .collection('reservas')
        .doc(reservaId)
        .collection('recorrido')
        .orderBy('timestamp')
        .snapshots()
        .listen((snap) {
      final puntos = snap.docs
          .where((d) => d['lat'] != null && d['lng'] != null)
          .map((d) => LatLng(
                (d['lat'] as num).toDouble(),
                (d['lng'] as num).toDouble(),
              ))
          .toList();

      setState(() {
        if (puntos.length > 1) {
          _polylines[reservaId] = Polyline(
            polylineId: PolylineId(reservaId),
            points: puntos,
            color: Colors.green,
            width: 5,
          );
        } else {
          _polylines.remove(reservaId);
        }
      });
    });
  }

  bool _tieneSenal(Map<String, dynamic> vehiculo) {
    if (vehiculo['ultima_actualizacion'] == null) return false;
    try {
      Timestamp ts = vehiculo['ultima_actualizacion'];
      DateTime ultima = ts.toDate();
      Duration diferencia = DateTime.now().difference(ultima);
      return diferencia.inSeconds <= 40;
    } catch (e) {
      return false;
    }
  }

  void _actualizarMapa() {
    Set<Marker> nuevosMarkers = {};
    
    if (_currentPosition != null) {
      nuevosMarkers.add(
        Marker(
          markerId: const MarkerId('mi_empresa'),
          position: _currentPosition!,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          infoWindow: const InfoWindow(title: 'Tu ubicación (Empresa)'),
        ),
      );
    }

    for (var vehiculo in _vehiculosEnUso) {
      bool enLinea = _tieneSenal(vehiculo);
      nuevosMarkers.add(
        Marker(
          markerId: MarkerId(vehiculo['id']),
          position: LatLng(vehiculo['latitud_actual'], vehiculo['longitud_actual']),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            enLinea ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueRed
          ),
          infoWindow: InfoWindow(
            title: vehiculo['vehiculo_nombre'],
            snippet: enLinea ? 'En movimiento' : '⚠️ Sin señal reciente',
          ),
        ),
      );
    }

    setState(() {
      _markers = nuevosMarkers;
    });
  }

  void _centerOnUserLocation() {
    if (_currentPosition != null && _mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: _currentPosition!, zoom: 14),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Seguimiento en Tiempo Real'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _centerOnUserLocation,
            tooltip: 'Mi ubicación',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.green))
          : Column(
              children: [
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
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
                              'Vehículos en movimiento',
                              style: TextStyle(
                                fontSize: 14,
                                color: isDark ? Colors.white54 : Colors.grey,
                              ),
                            ),
                            Text(
                              '${_vehiculosEnUso.length}',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: _currentPosition == null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.location_off, size: 50, color: Colors.grey),
                              const SizedBox(height: 16),
                              Text(
                                'Obteniendo tu ubicación...',
                                style: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
                              ),
                            ],
                          ),
                        )
                      : GoogleMap(
                          onMapCreated: (controller) {
                            _mapController = controller;
                          },
                          initialCameraPosition: CameraPosition(
                            target: _currentPosition!,
                            zoom: 13,
                          ),
                          markers: _markers,
                          polylines: _polylines.values.toSet(),
                          myLocationEnabled: true,
                          myLocationButtonEnabled: false,
                          zoomControlsEnabled: true,
                          compassEnabled: true,
                        ),
                ),
                if (_vehiculosEnUso.isNotEmpty)
                  Container(
                    height: 120,
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.grey.shade800 : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _vehiculosEnUso.length,
                      itemBuilder: (context, index) {
                        final vehiculo = _vehiculosEnUso[index];
                        final enLinea = _tieneSenal(vehiculo);
                        
                        return Padding(
                          padding: const EdgeInsets.all(12),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.grey.shade700 : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  vehiculo['vehiculo_nombre'],
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.circle, 
                                      size: 10, 
                                      color: enLinea ? Colors.green : Colors.red,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      enLinea ? 'Rastreando...' : 'Sin señal', 
                                      style: TextStyle(
                                        fontSize: 12, 
                                        color: enLinea ? Colors.green : Colors.red,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
    );
  }
}