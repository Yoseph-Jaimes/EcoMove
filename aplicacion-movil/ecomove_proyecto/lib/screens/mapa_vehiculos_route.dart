import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class MapaVehiculosRoute extends StatefulWidget {
  @override
  _MapaVehiculosRouteState createState() => _MapaVehiculosRouteState();
}

class _MapaVehiculosRouteState extends State<MapaVehiculosRoute> {
  GoogleMapController? _mapController;
  LatLng? _currentPosition;
  Set<Marker> _markers = {};
  StreamSubscription? _vehiculosSubscription;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _cargarVehiculosEnTiempoReal();
  }

  @override
  void dispose() {
    _vehiculosSubscription?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _mostrarError('Activa el GPS para ver tu ubicación');
        setState(() {
          _isLoading = false;
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _mostrarError('Permiso de ubicación denegado');
          setState(() {
            _isLoading = false;
          });
          return;
        }
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      
      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
        _isLoading = false;
      });

      if (_mapController != null && _currentPosition != null) {
        _mapController!.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(target: _currentPosition!, zoom: 14),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _mostrarError('Error al obtener ubicación');
    }
  }

  void _cargarVehiculosEnTiempoReal() {
    _vehiculosSubscription = FirebaseFirestore.instance
        .collection('vehiculos_empresa')
        .where('estado', isEqualTo: 'disponible')
        .snapshots()
        .listen((snapshot) {
          Set<Marker> nuevosMarkers = {};
          
          // Marcador de mi ubicación
          if (_currentPosition != null) {
            nuevosMarkers.add(
              Marker(
                markerId: const MarkerId('mi_ubicacion'),
                position: _currentPosition!,
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
                infoWindow: const InfoWindow(title: 'Mi ubicación'),
              ),
            );
          }
          
          // Marcadores de vehículos reales
          for (var doc in snapshot.docs) {
            final data = doc.data();
            final latitud = data['latitud'];
            final longitud = data['longitud'];
            
            // 👈 FASE D: Usar coordenadas reales en lugar de _parseUbicacion
            if (latitud != null && longitud != null) {
              nuevosMarkers.add(
                Marker(
                  markerId: MarkerId(doc.id),
                  position: LatLng(latitud as double, longitud as double),
                  icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
                  infoWindow: InfoWindow(
                    title: data['nombre'] ?? 'Vehículo',
                    snippet: 'Disponibles: ${data['disponibles']} | \$${data['precio_minuto']}/min',
                  ),
                ),
              );
            }
          }
          
          setState(() {
            _markers = nuevosMarkers;
          });
        });
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.red),
    );
  }

  void _centerOnUserLocation() {
    if (_currentPosition != null && _mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: _currentPosition!, zoom: 15),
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
        title: const Text('Vehículos Cercanos'),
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
          : _currentPosition == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.location_off, size: 80, color: Colors.grey),
                      const SizedBox(height: 16),
                      Text(
                        'No se pudo obtener tu ubicación',
                        style: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _getCurrentLocation,
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                        child: const Text('Reintentar'),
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
                    zoom: 14,
                  ),
                  markers: _markers,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: true,
                  compassEnabled: true,
                ),
    );
  }
}