package uts.edu.dae.repository;

import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Map;
import java.util.concurrent.ExecutionException;

@Repository
public class ReservaRepository extends FirestoreRepository {

    public Map<String, Object> findById(String id) throws ExecutionException, InterruptedException {
        var doc = db().collection("reservas").document(id).get().get();
        if (!doc.exists()) return null;
        Map<String, Object> data = doc.getData();
        if (data != null) data.put("id", doc.getId());
        return data;
    }

    public List<Map<String, Object>> findByEmpresa(String empresaId) throws ExecutionException, InterruptedException {
        return mapDocs(getDocs(db().collection("reservas")
                .whereEqualTo("empresa_id", empresaId).get()));
    }

    public List<Map<String, Object>> findByUsuario(String usuarioId) throws ExecutionException, InterruptedException {
        return mapDocs(getDocs(db().collection("reservas")
                .whereEqualTo("usuario_id", usuarioId).get()));
    }

    public void actualizar(String id, Map<String, Object> cambios) throws ExecutionException, InterruptedException {
        db().collection("reservas").document(id).update(cambios).get();
    }

    public List<Map<String, Object>> findPendientesVencidas(int minutosGracia) throws ExecutionException, InterruptedException {
        List<Map<String, Object>> pendientes = mapDocs(getDocs(
                db().collection("reservas").whereEqualTo("estado", "pendiente_desbloqueo").get()));

        long ahoraMs = System.currentTimeMillis();
        long ventana = (long) minutosGracia * 60 * 1000;
        return pendientes.stream().filter(r -> {
            Object f = r.get("fecha_hora_inicio");
            if (f == null) return false;
            try {
                long inicioMs = java.time.Instant.parse(f.toString()).toEpochMilli();
                return (ahoraMs - inicioMs) > ventana;
            } catch (Exception e) {
                return false;
            }
        }).toList();
    }

    // 🔥 ESTE MÉTODO FALTABA EN EL REPOSITORIO CORRECTO
    public Map<String, Object> findByCodigoQr(String codigoQr) throws ExecutionException, InterruptedException {
        var query = db().collection("reservas")
                .whereEqualTo("codigo_qr", codigoQr)
                .whereEqualTo("estado", "pendiente_desbloqueo")
                .limit(1).get().get();
                
        if (query.isEmpty()) return null;
        
        var doc = query.getDocuments().get(0);
        Map<String, Object> data = doc.getData();
        if (data != null) {
            data.put("id", doc.getId());
        }
        return data;
    }
}