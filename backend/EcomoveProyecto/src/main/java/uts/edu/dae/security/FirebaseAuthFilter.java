package uts.edu.dae.security;

import com.google.cloud.firestore.DocumentSnapshot;
import com.google.cloud.firestore.Firestore;
import com.google.firebase.auth.FirebaseAuth;
import com.google.firebase.auth.FirebaseToken;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.List;
import java.util.Map;

@Component
public class FirebaseAuthFilter extends OncePerRequestFilter {

    private final FirebaseAuth firebaseAuth;
    private final Firestore firestore;

    public FirebaseAuthFilter(FirebaseAuth firebaseAuth, Firestore firestore) {
        this.firebaseAuth = firebaseAuth;
        this.firestore = firestore;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                    HttpServletResponse response,
                                    FilterChain filterChain) throws ServletException, IOException {

        String header = request.getHeader("Authorization");
        if (header == null || !header.startsWith("Bearer ")) {
            filterChain.doFilter(request, response);
            return;
        }

        String idToken = header.substring(7);
        try {
            FirebaseToken token = firebaseAuth.verifyIdToken(idToken);
            String uid = token.getUid();
            String email = token.getEmail();

            // Buscar el perfil del usuario en Firestore
            DocumentSnapshot doc = firestore.collection("usuarios").document(uid).get().get();

            // Fallback: si el doc no está por UID, buscar por email
            if (!doc.exists() && email != null) {
                var query = firestore.collection("usuarios")
                        .whereEqualTo("email", email).limit(1).get().get();
                if (!query.isEmpty()) {
                    doc = query.getDocuments().get(0);
                }
            }

            String rol = "CLIENTE";
            if (doc.exists() && doc.getData() != null && doc.getData().get("rol") != null) {
                rol = doc.getData().get("rol").toString().toUpperCase();
            }

            var authorities = List.of(new SimpleGrantedAuthority("ROLE_" + rol));
            var authentication = new UsernamePasswordAuthenticationToken(uid, null, authorities);
            authentication.setDetails(Map.of(
                    "uid", uid,
                    "email", email != null ? email : "",
                    "rol", rol,
                    "docId", doc.exists() ? doc.getId() : uid
            ));
            SecurityContextHolder.getContext().setAuthentication(authentication);

        } catch (Exception e) {
            // Token inválido → no autenticar. Spring devolverá 401/403 en el endpoint.
            SecurityContextHolder.clearContext();
        }

        filterChain.doFilter(request, response);
    }
}