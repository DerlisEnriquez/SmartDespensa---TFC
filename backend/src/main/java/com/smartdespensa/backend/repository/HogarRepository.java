package com.smartdespensa.backend.repository;

import com.smartdespensa.backend.model.Hogar;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface HogarRepository extends JpaRepository<Hogar, Long> {

    Optional<Hogar> findByCodigoInvitacion(String codigoInvitacion);
}
