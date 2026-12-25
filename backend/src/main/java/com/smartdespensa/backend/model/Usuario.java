package com.smartdespensa.backend.model;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalDateTime;

@Entity
@Table(name = "usuario")
@Getter
@Setter
@NoArgsConstructor
public class Usuario {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, length = 80)
    private String nombre;

    @Column(nullable = false, unique = true, length = 190)
    private String email;

    @Column(name = "password_hash", nullable = false, length = 100)
    private String passwordHash;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private RolUsuario rol = RolUsuario.USUARIO;

    @Column(nullable = false)
    private boolean activo = true;

    // Olvido de contraseña: vacíos si no hay ninguna solicitud en curso
    @Column(name = "reset_codigo_hash", length = 100)
    private String resetCodigoHash;

    @Column(name = "reset_expira_en")
    private LocalDateTime resetExpiraEn;

    @Column(name = "reset_intentos", nullable = false)
    private byte resetIntentos = 0;
}
