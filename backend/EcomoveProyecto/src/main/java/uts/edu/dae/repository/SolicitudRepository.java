package uts.edu.dae.repository;

import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Map;
import java.util.concurrent.ExecutionException;

@Repository
public class SolicitudRepository extends FirestoreRepository {

    public List<Map<String, Object>> findByEstado(String estado) throws ExecutionException, InterruptedException {
        return mapDocs(getDocs(db().collection("solicitudes_empresa")
                .whereEqualTo("estado", estado).get()));
    }

    public Map<String, Object> findById(String id) throws ExecutionException, InterruptedException {
        var doc = db().collection("solicitudes_empresa").document(id).get().get();
        if (!doc.exists()) return null;
        Map<String, Object> data = doc.getData();
        if (data != null) data.put("id", doc.getId());
        return data;
    }

    public void updateEstado(String id, String estado) throws ExecutionException, InterruptedException {
        db().collection("solicitudes_empresa").document(id).update("estado", estado).get();
    }
}