package com.flores.prestamoservice.dto;

import java.math.BigDecimal;

public record ResumenResponse(
        BigDecimal capitalPrestado,
        BigDecimal totalPorCobrar,
        BigDecimal gananciaEsperada
) {
}
