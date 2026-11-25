package com.flores.prestamoservice.dto;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.LocalDate;

public record PrestamoRequest(
        @NotBlank @Size(max = 100) String cliente,
        @NotBlank @Pattern(regexp = "[0-9]{8}") String dni,
        @NotNull @DecimalMin("0.01") @Digits(integer = 8, fraction = 2) BigDecimal monto,
        @NotNull @DecimalMin("0.00") @Digits(integer = 3, fraction = 2) BigDecimal interes,
        @NotNull LocalDate fechaVencimiento,
        Boolean pagado
) {
}
