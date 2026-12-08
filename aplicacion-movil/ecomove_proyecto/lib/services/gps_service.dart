import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class GpsService {
  Timer? _trackingTimer;

  // Inicia el seguimiento para una reserva específica
  void iniciarSeguimiento(String reservaId) {
    _trackingTimer?.cancel(); // Cancelar si había uno activo
    
    // Guardar cada 15 segundos para no saturar Firestore
    _trackingTimer = Timer.periodic(const Duration(seconds: 15), (timer) async {
      try {
        Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );

        // 1. Actualizar la última posición en el documento principal (para el mapa en vivo)
        await FirebaseFirestore.instance.collection('reservas').doc(reservaId).update({
          'latitud_actual': position.latitude,
          'longitud_actual': position.longitude,
          'ultima_actualizacion_ubicacion': FieldValue.serverTimestamp(),
        });

        // 2. Guardar el historial en una subcolección (para trazar la ruta después)
        await FirebaseFirestore.instance
            .collection('reservas')
            .doc(reservaId)
            .collection('recorrido')
            .add({
          'lat': position.latitude,
          'lng': position.longitude,
          'timestamp': FieldValue.serverTimestamp(),
        });

      } catch (e) {
        print('Error en seguimiento GPS: $e');
      }
    });
  }

  // Detiene el seguimiento (cuando se devuelve el vehículo)
  void detenerSeguimiento() {
    _trackingTimer?.cancel();
    _trackingTimer = null;
  }
}