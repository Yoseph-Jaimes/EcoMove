package uts.edu.dae.service;

import org.springframework.stereotype.Service;
import uts.edu.dae.repository.ReservaRepository;
import uts.edu.dae.repository.VehiculoRepository;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.ExecutionException;

@Service
public class ReservaService {

    private final ReservaRepository reservaRepo;
    private final VehiculoRepository vehiculoRepo;

    public ReservaService(ReservaRepository reservaRepo, VehiculoRepository vehiculoRepo) {
        this.reservaRepo = reservaRepo;
        this.vehiculoRepo = vehiculoRepo;
    }

    public Map<String, Object> escanearQr(String reservaId, String empresaId) throws ExecutionException, InterruptedException {
        Map<String, Object> reserva = reservaRepo.findById(reservaId);
        if (reserva == null) throw new IllegalArgumentException("Reserva no encontrada.");
        
        if (!empresaId.equals(reserva.get("empresa_id")))
            throw new IllegalStateException("La reserva no pertenece a esta empresa.");
            
        if (!"pendiente_desbloqueo".equals(reserva.get("estado")))
            throw new IllegalStateException("La reserva no está pendiente de desbloqueo.");

        String fechaInicio = (String) reserva.get("fecha_hora_inicio");
        if (fechaInicio == null) throw new IllegalStateException("La reserva no tiene fecha_hora_inicio.");

        Instant inicio = Instant.parse(fechaInicio);
        Instant ahora = Instant.now();

        long diffSegundos = ahora.getEpochSecond() - inicio.getEpochSecond();
        
        // Regla de negocio: 5 minutos antes, 10 minutos después
        if (diffSegundos < -5 * 60) {
            throw new IllegalStateException("Aún faltan más de 5 minutos para poder escanear el QR.");
        }
        if (diffSegundos > 10 * 60) {
            throw new IllegalStateException("Pasaron más de 10 minutos desde la hora de inicio. La reserva debe auto-cancelarse.");
        }

        Map<String, Object> cambios = new HashMap<>();
        cambios.put("estado", "en_uso");
        cambios.put("hora_inicio", ahora.toString());
        cambios.put("ultima_actualizacion_ubicacion", ahora.toString());
        reservaRepo.actualizar(reservaId, cambios);

        return Map.of("mensaje", "QR validado. Reserva en uso.", "hora_inicio", ahora.toString());
    }

    public Map<String, Object> devolver(String reservaId, String empresaId) throws ExecutionException, InterruptedException {
        Map<String, Object> reserva = reservaRepo.findById(reservaId);
        if (reserva == null) throw new IllegalArgumentException("Reserva no encontrada.");
        
        if (!empresaId.equals(reserva.get("empresa_id")))
            throw new IllegalStateException("La reserva no pertenece a esta empresa.");
            
        if (!"en_uso".equals(reserva.get("estado")))
            throw new IllegalStateException("La reserva no está en uso.");

        String horaInicio = (String) reserva.get("hora_inicio");
        if (horaInicio == null) throw new IllegalStateException("La reserva no tiene hora_inicio registrada.");
        
        Instant inicio = Instant.parse(horaInicio);
        Instant fin = Instant.now();

        double minutosContratados = toDouble(reserva.get("tiempo_minutos"));
        double minutosReales = ChronoUnit.MINUTES.between(inicio, fin);

        double tarifaBase = toDouble(reserva.getOrDefault("tarifa_base", 500));
        double porcentajeRecargo = toDouble(reserva.getOrDefault("porcentaje_recargo", 20));

        double horasContratadas = minutosContratados / 60.0;
        double horasReales = minutosReales / 60.0;
        double horasExtra = Math.max(0, horasReales - horasContratadas);

        double costoBase = horasContratadas * tarifaBase;
        double costoExtra = horasExtra * tarifaBase * (1 + porcentajeRecargo / 100.0);
        double costoTotal = costoBase + costoExtra;

        Map<String, Object> cambios = new HashMap<>();
        cambios.put("estado", "completada");
        cambios.put("hora_fin", fin.toString());
        cambios.put("costo_total", Math.round(costoTotal * 100.0) / 100.0);
        reservaRepo.actualizar(reservaId, cambios);

        // Devolver stock al vehículo
        String vehiculoId = (String) reserva.get("vehiculo_id");
        if (vehiculoId != null) {
            Map<String, Object> v = vehiculoRepo.findById(vehiculoId);
            if (v != null) {
                int disponibles = (int) toDouble(v.get("disponibles"));
                vehiculoRepo.actualizarDisponibles(vehiculoId, disponibles + 1);
            }
        }

        return Map.of(
                "mensaje", "Devolución registrada exitosamente.",
                "minutos_reales", minutosReales,
                "horas_extra", Math.round(horasExtra * 100.0) / 100.0,
                "costo_total", Math.round(costoTotal * 100.0) / 100.0
        );
    }

    private double toDouble(Object o) {
        if (o == null) return 0;
        if (o instanceof Number n) return n.doubleValue();
        try { return Double.parseDouble(o.toString()); } catch (Exception e) { return 0; }
    }
}