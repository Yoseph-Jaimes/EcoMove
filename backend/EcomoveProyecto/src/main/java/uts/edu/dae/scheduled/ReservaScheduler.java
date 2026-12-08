package uts.edu.dae.scheduled;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import uts.edu.dae.repository.ReservaRepository;
import uts.edu.dae.repository.VehiculoRepository;

import java.time.Instant;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Component
public class ReservaScheduler {

    private static final Logger log = LoggerFactory.getLogger(ReservaScheduler.class);
    private static final int MINUTOS_GRACIA = 10;

    private final ReservaRepository reservaRepo;
    private final VehiculoRepository vehiculoRepo;

    public ReservaScheduler(ReservaRepository reservaRepo, VehiculoRepository vehiculoRepo) {
        this.reservaRepo = reservaRepo;
        this.vehiculoRepo = vehiculoRepo;
    }

    /**
     * Cada 60 segundos revisa reservas pendientes de desbloqueo vencidas.
     * Si pasaron más de 10 minutos desde fecha_hora_inicio, las cancela
     * y devuelve el stock al vehículo.
     */
    @Scheduled(fixedRate = 60_000, initialDelay = 10_000)
    public void autoCancelarReservasVencidas() {
        try {
            List<Map<String, Object>> vencidas = reservaRepo.findPendientesVencidas(MINUTOS_GRACIA);
            if (vencidas.isEmpty()) return;

            log.info("🔁 Auto-cancelación: {} reserva(s) vencida(s) detectada(s).", vencidas.size());

            for (Map<String, Object> reserva : vencidas) {
                String reservaId = (String) reserva.get("id");
                String vehiculoId = (String) reserva.get("vehiculo_id");

                Map<String, Object> cambios = new HashMap<>();
                cambios.put("estado", "cancelada");
                cambios.put("fecha_cancelacion", Instant.now().toString());
                cambios.put("motivo_cancelacion", "auto_cancelacion_tiempo_excedido");
                reservaRepo.actualizar(reservaId, cambios);

                if (vehiculoId != null) {
                    Map<String, Object> v = vehiculoRepo.findById(vehiculoId);
                    if (v != null) {
                        int disponibles = (int) toDouble(v.get("disponibles"));
                        vehiculoRepo.actualizarDisponibles(vehiculoId, disponibles + 1);
                    }
                }

                log.info("   └─ Reserva {} cancelada. Vehículo {} +1 stock.", reservaId, vehiculoId);
            }
        } catch (Exception e) {
            log.error("Error en tarea de auto-cancelación: {}", e.getMessage(), e);
        }
    }

    private double toDouble(Object o) {
        if (o == null) return 0;
        if (o instanceof Number n) return n.doubleValue();
        try { return Double.parseDouble(o.toString()); } catch (Exception e) { return 0; }
    }
}