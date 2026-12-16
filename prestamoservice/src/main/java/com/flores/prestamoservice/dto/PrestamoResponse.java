package com.flores.prestamoservice.dto;

import java.util.List;
import java.time.LocalDate;

public record PrestamoResponse(Long id,Long clienteId,String nombre,long capital,long interes,
 int semanas,LocalDate inicio,long total,long saldo,List<Cuota> cuotas,List<Abono> pagos,int dias,String medio,String firma,boolean bloqueado,boolean reprogramado) {
 public record Cuota(int numero, LocalDate vence,long monto,long pagado){}
 public record Abono(Long id,long monto,String metodo,String nota,LocalDate fecha,String motivo,boolean adjunto){}
}

