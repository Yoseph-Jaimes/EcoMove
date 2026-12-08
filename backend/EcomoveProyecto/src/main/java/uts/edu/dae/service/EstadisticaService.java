package uts.edu.dae.service;

import org.springframework.stereotype.Service;
import uts.edu.dae.repository.ReservaRepository;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ExecutionException;

@Service
public class EstadisticaService {

    private final ReservaRepository reservaRepo;

    public EstadisticaService(ReservaRepository reservaRepo) {
        this.reservaRepo = reservaRepo;
    }

    public Map<String, Object> estadisticasPorEmpresa(String empresaId) throws ExecutionException, InterruptedException {
        List<Map<String, Object>> reservas = reservaRepo.findByEmpresa(empresaId);

        double ingresosTotales = 0;
        int completadas = 0;
        int activas = 0;
        int canceladas = 0;

        // Ingresos por día (últimos 7 días)
        Map<String, Double> ingresosPorDia = new LinkedHashMap<>();
        DateTimeFormatter fmt = DateTimeFormatter.ofPattern("yyyy-MM-dd");
        ZoneId zone = ZoneId.systemDefault();

        for (int i = 6; i >= 0; i--) {
            LocalDate dia = LocalDate.now(zone).minusDays(i);
            ingresosPorDia.put(dia.format(fmt), 0.0);
        }

        for (Map<String, Object> r : reservas) {
            String estado = String.valueOf(r.getOrDefault("estado", ""));
            double costo = toDouble(r.get("costo_total"));

            switch (estado) {
                case "completada" -> {
                    completadas++;
                    ingresosTotales += costo;
                    Object fechaFin = r.get("hora_fin");
                    if (fechaFin != null) {
                        try {
                            Instant inst = Instant.parse(fechaFin.toString());
                            String dia = inst.atZone(zone).toLocalDate().format(fmt);
                            if (ingresosPorDia.containsKey(dia)) {
                                ingresosPorDia.put(dia, ingresosPorDia.get(dia) + costo);
                            }
                        } catch (Exception ignored) {}
                    }
                }
                case "en_uso" -> activas++;
                case "cancelada" -> canceladas++;
            }
        }

        // Preparar arrays para Chart.js
        List<String> labels = new ArrayList<>(ingresosPorDia.keySet());
        List<Double> valores = new ArrayList<>(ingresosPorDia.values());

        Map<String, Object> result = new HashMap<>();
        result.put("ingresos_totales", Math.round(ingresosTotales * 100.0) / 100.0);
        result.put("reservas_completadas", completadas);
        result.put("reservas_activas", activas);
        result.put("reservas_canceladas", canceladas);
        result.put("grafico_labels", labels);
        result.put("grafico_valores", valores);
        return result;
    }

    private double toDouble(Object o) {
        if (o == null) return 0;
        if (o instanceof Number n) return n.doubleValue();
        try { return Double.parseDouble(o.toString()); } catch (Exception e) { return 0; }
    }
}