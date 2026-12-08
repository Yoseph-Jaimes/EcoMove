package uts.edu.dae.service;

import org.springframework.stereotype.Service;
import uts.edu.dae.repository.EmpresaRepository;

import java.util.Map;
import java.util.concurrent.ExecutionException;

@Service
public class EmpresaService {

    private final EmpresaRepository empresaRepo;

    public EmpresaService(EmpresaRepository empresaRepo) {
        this.empresaRepo = empresaRepo;
    }

    public Map<String, Object> perfilPorUsuario(String uid) throws ExecutionException, InterruptedException {
        Map<String, Object> empresa = empresaRepo.findByUsuario(uid);
        if (empresa == null) {
            throw new IllegalArgumentException("El usuario no tiene una empresa asociada o no ha sido aprobada.");
        }
        return empresa;
    }
}