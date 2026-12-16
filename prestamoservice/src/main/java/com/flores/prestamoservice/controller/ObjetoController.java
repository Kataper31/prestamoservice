package com.flores.prestamoservice.controller;

import java.util.*;
import java.security.Principal;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.*;
import com.flores.prestamoservice.dto.*;
import com.flores.prestamoservice.service.Operaciones;

@RestController
@lombok.RequiredArgsConstructor
public class ObjetoController {
 private final Operaciones operaciones;
 @GetMapping("/bienes") public Object lista(Principal p){return operaciones.inventario(p.getName());}
 @GetMapping("/bienes/{id}") public Object ver(Principal p,@PathVariable Long id){return operaciones.ficha(p.getName(),id);}
 @PostMapping("/bienes") public Object crear(Principal p,@Valid @RequestBody BienRequest r){return operaciones.crear(p.getName(),r);}
 @PutMapping("/bienes/{id}/cerrar") public Object cerrar(Principal p,@PathVariable Long id,@RequestBody Map<String,String> r){
  return operaciones.cerrar(p.getName(),id,r.get("evidencia"));
 }
 @GetMapping("/prestamos/{id}/planes") public Object planes(Principal p,@PathVariable Long id){return operaciones.historial(p.getName(),id);}
 @PostMapping("/prestamos/{id}/planes") public Object plan(Principal p,@PathVariable Long id,@Valid @RequestBody PlanRequest r){
  return operaciones.reprogramar(p.getName(),id,r);
 }
}
