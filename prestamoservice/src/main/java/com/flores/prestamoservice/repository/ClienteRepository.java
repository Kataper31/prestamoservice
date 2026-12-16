package com.flores.prestamoservice.repository;

import com.flores.prestamoservice.entity.Cliente;
import java.util.*;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.*;

public interface ClienteRepository extends JpaRepository<Cliente,Long> {
 List<Cliente> findByTitularOrderByNombre(String titular);
 @Lock(LockModeType.PESSIMISTIC_WRITE)
 Optional<Cliente> findByIdAndTitular(Long id,String titular);
}
