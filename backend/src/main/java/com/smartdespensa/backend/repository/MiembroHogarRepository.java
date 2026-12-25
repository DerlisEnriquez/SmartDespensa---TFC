package com.smartdespensa.backend.repository;

import com.smartdespensa.backend.model.MiembroHogar;
import com.smartdespensa.backend.model.MiembroHogarId;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface MiembroHogarRepository extends JpaRepository<MiembroHogar, MiembroHogarId> {

    // Hogares a los que pertenece un usuario
    List<MiembroHogar> findByUsuarioId(Long usuarioId);

    // Miembros de un hogar
    List<MiembroHogar> findByHogarId(Long hogarId);
}
