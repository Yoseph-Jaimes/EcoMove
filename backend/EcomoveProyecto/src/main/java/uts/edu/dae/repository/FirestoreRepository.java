package uts.edu.dae.repository;

import com.google.api.core.ApiFuture;
import com.google.cloud.firestore.Firestore;
import com.google.cloud.firestore.QueryDocumentSnapshot;
import com.google.cloud.firestore.QuerySnapshot;
import com.google.firebase.cloud.FirestoreClient;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ExecutionException;

public abstract class FirestoreRepository {

    protected Firestore db() {
        return FirestoreClient.getFirestore();
    }

    protected List<Map<String, Object>> mapDocs(List<QueryDocumentSnapshot> docs) {
        List<Map<String, Object>> list = new ArrayList<>();
        for (QueryDocumentSnapshot doc : docs) {
            Map<String, Object> data = new HashMap<>(doc.getData());
            data.put("id", doc.getId());
            list.add(data);
        }
        return list;
    }

    protected List<QueryDocumentSnapshot> getDocs(ApiFuture<QuerySnapshot> future)
            throws ExecutionException, InterruptedException {
        return future.get().getDocuments();
    }
}
