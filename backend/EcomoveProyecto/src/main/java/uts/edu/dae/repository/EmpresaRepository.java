package uts.edu.dae.repository;

import org.springframework.stereotype.Repository;

import java.util.Map;
import java.util.concurrent.ExecutionException;

@Repository
public class EmpresaRepository extends FirestoreRepository {

    public String crear(Map<String, Object> empresa) throws ExecutionException, InterruptedException {
        var ref = db().collection("empresas").add(empresa).get();
        return ref.getId();
    }

    public boolean existePorUsuario(String idUsuario) throws ExecutionException, InterruptedException {
        var query = db().collection("empresas")
                .whereEqualTo("id_usuario", idUsuario).limit(1).get().get();
        return !query.isEmpty();
    }

    public Map<String, Object> findByUsuario(String idUsuario) throws ExecutionException, InterruptedException {
        var query = db().collection("empresas")
                .whereEqualTo("id_usuario", idUsuario).limit(1).get().get();
        if (query.isEmpty()) return null;
        var doc = query.getDocuments().get(0);
        Map<String, Object> data = doc.getData();
        if (data != null) data.put("id", doc.getId());
        return data;
    }

    public Map<String, Object> findById(String id) throws ExecutionException, InterruptedException {
        var doc = db().collection("empresas").document(id).get().get();
        if (!doc.exists()) return null;
        Map<String, Object> data = doc.getData();
        if (data != null) data.put("id", doc.getId());
        return data;
    }
    public java.util.List<java.util.Map<String, Object>> findAll() throws ExecutionException, InterruptedException {
        return mapDocs(getDocs(db().collection("empresas").get()));
    }
    
}