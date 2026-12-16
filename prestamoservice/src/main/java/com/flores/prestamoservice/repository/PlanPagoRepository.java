package com.flores.prestamoservice.repository;

import com.flores.prestamoservice.entity.PlanPago;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.*;
import jakarta.persistence.LockModeType;

public interface PlanPagoRepository extends JpaRepository<PlanPago,Long>{
 Optional<PlanPago> findFirstByCreditoIdOrderByIdDesc(Long id);
 List<PlanPago> findByCreditoIdOrderByIdDesc(Long id);
 boolean existsByCreditoId(Long id);
}
