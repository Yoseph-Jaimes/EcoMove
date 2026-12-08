import 'package:cloud_firestore/cloud_firestore.dart';
import 'gps_service.dart';

class AlquilerService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GpsService _gpsService = GpsService();

  Map<String, dynamic> calcularDevolucion({
    required DateTime horaInicio,
    required int tiempoContratadoMinutos,
    required int tarifaBase,
    required int porcentajeRecargo,
  }) {
    final DateTime horaFin = DateTime.now();
    final Duration diferencia = horaFin.difference(horaInicio);
    final int tiempoRealMinutos = diferencia.inMinutes;

    if (tiempoRealMinutos <= tiempoContratadoMinutos) {
      return {
        'tiempoRealMinutos': tiempoRealMinutos,
        'horasExtra': 0,
        'costoFinal': tarifaBase * tiempoContratadoMinutos,
        'recargoAplicado': 0,
      };
    }

    final int minutosExceso = tiempoRealMinutos - tiempoContratadoMinutos;
    final int horasExtra = (minutosExceso / 60).ceil();
    final double costoExtra = horasExtra * tarifaBase * 60 * (1 + (porcentajeRecargo / 100));
    final int costoFinal = (tarifaBase * tiempoContratadoMinutos) + costoExtra.round();

    return {
      'tiempoRealMinutos': tiempoRealMinutos,
      'horasExtra': horasExtra,
      'costoFinal': costoFinal,
      'recargoAplicado': porcentajeRecargo,
    };
  }

  Future<Map<String, dynamic>> finalizarAlquiler({
    required String reservaId,
    required String vehiculoId,
    required String? empresaId,
    required DateTime horaInicio,
    required int tiempoContratadoMinutos,
    required int tarifaBase,
    required int porcentajeRecargo,
  }) async {
    final calculo = calcularDevolucion(
      horaInicio: horaInicio,
      tiempoContratadoMinutos: tiempoContratadoMinutos,
      tarifaBase: tarifaBase,
      porcentajeRecargo: porcentajeRecargo,
    );

    _gpsService.detenerSeguimiento();

    await _firestore.collection('reservas').doc(reservaId).update({
      'estado': 'completada',
      'hora_fin': FieldValue.serverTimestamp(),
      'tiempo_real_minutos': calculo['tiempoRealMinutos'],
      'costo_total': calculo['costoFinal'],
    });

    final String coleccion = (empresaId != null && empresaId.isNotEmpty) 
        ? 'vehiculos_empresa' 
        : 'vehiculos';

    final vehiculoDoc = await _firestore.collection(coleccion).doc(vehiculoId).get();
    if (vehiculoDoc.exists) {
      int disponibles = vehiculoDoc['disponibles'] ?? 0;
      final nuevoStock = disponibles + 1;
      await _firestore.collection(coleccion).doc(vehiculoId).update({
        'disponibles': nuevoStock,
        'estado': 'disponible', // 👈 CAMBIO: Vuelve a disponible
      });
    }

    return calculo;
  }
}