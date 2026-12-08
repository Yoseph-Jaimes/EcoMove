package uts.edu.dae.repository;

import org.springframework.stereotype.Repository;

import java.util.Map;
import java.util.concurrent.ExecutionException;

@Repository
public class UsuarioRepository extends FirestoreRepository {

    public Map<String, Object> findById(String uid) throws ExecutionException, InterruptedException {
        var doc = db().collection("usuarios").document(uid).get().get();
        if (!doc.exists()) return null;
        Map<String, Object> data = doc.getData();
        if (data != null) data.put("id", doc.getId());
        return data;
    }

    public Map<String, Object> findByEmail(String email) throws ExecutionException, InterruptedException {
        var query = db().collection("usuarios").whereEqualTo("email", email).limit(1).get().get();
        if (query.isEmpty()) return null;
        var doc = query.getDocuments().get(0);
        Map<String, Object> data = doc.getData();
        if (data != null) data.put("id", doc.getId());
        return data;
    }

    public void updateRol(String uid, String rol) throws ExecutionException, InterruptedException {
        db().collection("usuarios").document(uid).update("rol", rol).get();
    }
}