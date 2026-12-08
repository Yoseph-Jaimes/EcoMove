package uts.edu.dae.service;

import com.google.cloud.storage.BlobId;
import com.google.cloud.storage.BlobInfo;
import com.google.cloud.storage.Storage;
import com.google.firebase.FirebaseApp;
import com.google.firebase.cloud.StorageClient;
import org.springframework.stereotype.Service;

import java.util.Base64;
import java.util.UUID;

@Service
public class StorageService {

    public String subirImagenBase64(String base64Image, String carpeta) {
        try {
            if (base64Image == null || base64Image.isEmpty()) return null;

            String base64Data = base64Image.contains(",") ? base64Image.split(",")[1] : base64Image;
            byte[] bytes = Base64.getDecoder().decode(base64Data);
            String nombreArchivo = carpeta + "/" + UUID.randomUUID().toString() + ".jpg";

            // 🔥 Obtener el bucket desde FirebaseApp (asegúrate de tener configurado el setStorageBucket en FirebaseConfig)
            String bucketName = FirebaseApp.getInstance().getOptions().getStorageBucket();
            System.out.println("📸 Intentando subir a bucket: " + bucketName);
            
            Storage storage = StorageClient.getInstance().bucket(bucketName).getStorage();
            BlobId blobId = BlobId.of(bucketName, nombreArchivo);
            
            BlobInfo blobInfo = BlobInfo.newBuilder(blobId)
                    .setContentType("image/jpeg")
                    .setAcl(java.util.List.of(com.google.cloud.storage.Acl.of(com.google.cloud.storage.Acl.User.ofAllUsers(), com.google.cloud.storage.Acl.Role.READER)))
                    .build();

            storage.create(blobInfo, bytes);

            System.out.println("✅ Imagen subida correctamente.");
            return String.format("https://storage.googleapis.com/%s/%s", bucketName, nombreArchivo);

        } catch (Exception e) {
            // 🔥 IMPRIMIR EL ERROR REAL EN CONSOLA
            System.err.println("❌ Error subiendo imagen a Storage: " + e.getMessage());
            e.printStackTrace(); 
            throw new RuntimeException("Error al subir la imagen: " + e.getMessage());
        }
    }
}