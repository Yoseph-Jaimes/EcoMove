
package uts.edu.dae.config;

import com.google.auth.oauth2.GoogleCredentials;
import com.google.cloud.firestore.Firestore;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.auth.FirebaseAuth;
import com.google.firebase.cloud.FirestoreClient;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.io.ClassPathResource;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;

@Configuration
public class FirebaseConfig {

    @Value("${firebase.project-id:ecomove-b649f}")
    private String projectId;

    @Value("${firebase.credentials-path:serviceAccountKey.json}")
    private String credentialsPath;

    @Bean
    public FirebaseApp firebaseApp() throws IOException {

        if (!FirebaseApp.getApps().isEmpty()) {
            return FirebaseApp.getInstance();
        }

        String credentialsJson = System.getenv("FIREBASE_SERVICE_ACCOUNT_JSON");

        InputStream serviceAccount;

        if (credentialsJson != null && !credentialsJson.isBlank()) {

            // Render: cargar credenciales desde variable de entorno
            serviceAccount = new ByteArrayInputStream(
                    credentialsJson.getBytes(StandardCharsets.UTF_8)
            );

            System.out.println("Cargando credenciales Firebase desde Render.");

        } else {

            // Desarrollo local: cargar archivo desde resources
            serviceAccount = new ClassPathResource(credentialsPath).getInputStream();

            System.out.println("Cargando credenciales Firebase desde archivo local.");
        }

        try (InputStream credentialsStream = serviceAccount) {

            GoogleCredentials credentials =
                    GoogleCredentials.fromStream(credentialsStream);

            FirebaseOptions options = FirebaseOptions.builder()
                    .setCredentials(credentials)
                    .setProjectId(projectId)
                    .setStorageBucket("ecomove-b649f.firebasestorage.app")
                    .build();

            FirebaseApp app = FirebaseApp.initializeApp(options);

            System.out.println("Firebase inicializado para proyecto: " + projectId);

            return app;
        }
    }

    @Bean
    public Firestore firestore(FirebaseApp app) {
        System.out.println("Firestore conectado.");
        return FirestoreClient.getFirestore(app);
    }

    @Bean
    public FirebaseAuth firebaseAuth(FirebaseApp app) {
        System.out.println("Firebase Auth disponible.");
        return FirebaseAuth.getInstance(app);
    }
}
