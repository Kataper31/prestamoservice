package com.flores.prestamoservice.repository;

import com.flores.prestamoservice.entity.Prestamo;
import java.util.*;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.*;

public interface PrestamoRepository extends JpaRepository<Prestamo,Long> {
 List<Prestamo> findByClienteTitularOrderByIdDesc(String titular);
 boolean existsByClienteId(Long id);
 @Lock(LockModeType.PESSIMISTIC_WRITE)
 Optional<Prestamo> findByIdAndClienteTitular(Long id,String titular);
}
