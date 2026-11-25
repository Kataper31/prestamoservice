package com.flores.prestamoservice.repository;

import com.flores.prestamoservice.entity.Prestamo;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface PrestamoRepository extends JpaRepository<Prestamo, Long> {
    List<Prestamo> findByUsuarioEmailOrderByIdDesc(String email);
    Optional<Prestamo> findByIdAndUsuarioEmail(Long id, String email);
}
