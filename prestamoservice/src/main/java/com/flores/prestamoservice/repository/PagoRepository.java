package com.flores.prestamoservice.repository;

import com.flores.prestamoservice.entity.Pago;
import java.util.*;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.*;

public interface PagoRepository extends JpaRepository<Pago,Long> {
 List<Pago> findByPrestamoIdOrderByIdDesc(Long id);
}
