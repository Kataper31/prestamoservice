package com.flores.prestamoservice.dto;

import com.flores.prestamoservice.entity.Prestamo;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;

public record PrestamoResponse(
        Long id,
        String cliente,
        String dni,
        BigDecimal monto,
        BigDecimal interes,
        LocalDate fechaPrestamo,
        LocalDate fechaVencimiento,
        Boolean pagado,
        BigDecimal totalCobrar
) {
    public static PrestamoResponse from(Prestamo prestamo) {
        return new PrestamoResponse(
                prestamo.getId(),
                prestamo.getCliente(),
                prestamo.getDni(),
                prestamo.getMonto(),
                prestamo.getInteres(),
                prestamo.getFechaPrestamo(),
                prestamo.getFechaVencimiento(),
                prestamo.getPagado(),
                calcularTotal(prestamo.getMonto(), prestamo.getInteres())
        );
    }

    public static BigDecimal calcularTotal(BigDecimal monto, BigDecimal interes) {
        BigDecimal ganancia = monto.multiply(interes).movePointLeft(2);
        return monto.add(ganancia).setScale(2, RoundingMode.HALF_UP);
    }
}
