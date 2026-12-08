package uts.edu.dae.controller;

import org.springframework.http.ResponseEntity;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;
import uts.edu.dae.repository.UsuarioRepository;

import java.util.Map;

@RestController
@RequestMapping("/api/usuarios")
public class UsuarioController {

    private final UsuarioRepository usuarioRepo;

    public UsuarioController(UsuarioRepository usuarioRepo) {
        this.usuarioRepo = usuarioRepo;
    }

    @GetMapping("/perfil")
    public ResponseEntity<?> miPerfil() {
        try {
            var auth = SecurityContextHolder.getContext().getAuthentication();
            String uid = (String) auth.getPrincipal();
            Map<String, Object> usuario = usuarioRepo.findById(uid);
            
            if (usuario == null) {
                return ResponseEntity.status(404).body(Map.of("error", "Usuario no encontrado en Firestore."));
            }
            return ResponseEntity.ok(usuario);
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of("error", e.getMessage()));
        }
    }
}