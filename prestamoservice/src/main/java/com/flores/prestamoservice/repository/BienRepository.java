package com.flores.prestamoservice.repository;

import com.flores.prestamoservice.entity.Bien;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.*;
import jakarta.persistence.LockModeType;

public interface BienRepository extends JpaRepository<Bien,Long>{
 List<Bien> findByTitularOrderByIdDesc(String email);
 @org.springframework.data.jpa.repository.Lock(LockModeType.PESSIMISTIC_WRITE)
 Optional<Bien> findByIdAndTitular(Long id,String email);
 boolean existsByPrestamoId(Long id);
 boolean existsByPagoId(Long id);
 boolean existsByClienteId(Long id);
}
