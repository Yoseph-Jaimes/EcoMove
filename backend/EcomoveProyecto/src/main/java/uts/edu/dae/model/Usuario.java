package uts.edu.dae.model;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class Usuario {
    private String uid;
    private String nombre;
    private String email;
    private String telefono;
    private String rol;          // cliente | empresa | admin
    private String fotoUrl;
    private String direccion;
    private String fechaRegistro;
}