package com.flores.prestamoservice.repository;

import com.flores.prestamoservice.entity.Evento;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.*;
import jakarta.persistence.LockModeType;

public interface EventoRepository extends JpaRepository<Evento,Long>{
 List<Evento> findTop100ByOrderByIdDesc();
 List<Evento> findByTitularAndCreditoOrderByIdDesc(String email,Long id);
 List<Evento> findByAccionOrderByIdDesc(String accion);
}
