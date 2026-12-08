package uts.edu.dae.repository;

import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Map;
import java.util.concurrent.ExecutionException;

@Repository
public class VehiculoRepository extends FirestoreRepository {

    public List<Map<String, Object>> findByEmpresa(String empresaId) throws ExecutionException, InterruptedException {
        return mapDocs(getDocs(db().collection("vehiculos_empresa")
                .whereEqualTo("empresa_id", empresaId).get()));
    }

    public Map<String, Object> findById(String id) throws ExecutionException, InterruptedException {
        var doc = db().collection("vehiculos_empresa").document(id).get().get();
        if (!doc.exists()) return null;
        Map<String, Object> data = doc.getData();
        if (data != null) data.put("id", doc.getId());
        return data;
    }

    public void actualizarEstado(String id, String estado) throws ExecutionException, InterruptedException {
        db().collection("vehiculos_empresa").document(id).update("estado", estado).get();
    }

    public void actualizarDisponibles(String id, int disponibles) throws ExecutionException, InterruptedException {
        db().collection("vehiculos_empresa").document(id).update("disponibles", disponibles).get();
    }
    public String crear(Map<String, Object> vehiculo) throws ExecutionException, InterruptedException {
        var ref = db().collection("vehiculos_empresa").add(vehiculo).get();
        return ref.getId();
    }
    public java.util.List<java.util.Map<String, Object>> findAll() throws ExecutionException, InterruptedException {
        return mapDocs(getDocs(db().collection("vehiculos_empresa").get()));
    }
}