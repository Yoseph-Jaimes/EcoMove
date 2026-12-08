package uts.edu.dae.controller;

import org.springframework.http.ResponseEntity;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;
import uts.edu.dae.repository.ReservaRepository;

import java.util.Map;

@RestController
@RequestMapping("/api/reservas")
public class ReservaController {

    private final ReservaRepository reservaRepo;

    public ReservaController(ReservaRepository reservaRepo) {
        this.reservaRepo = reservaRepo;
    }

    private String getUid() {
        var auth = SecurityContextHolder.getContext().getAuthentication();
        return (String) auth.getPrincipal();
    }

    @GetMapping("/mis-reservas")
    public ResponseEntity<?> misReservas() {
        try {
            return ResponseEntity.ok(reservaRepo.findByUsuario(getUid()));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of("error", e.getMessage()));
        }
    }
}