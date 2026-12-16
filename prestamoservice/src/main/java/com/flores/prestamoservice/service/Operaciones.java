package com.flores.prestamoservice.service;

import com.flores.prestamoservice.entity.*;
import com.flores.prestamoservice.dto.*;
import com.flores.prestamoservice.repository.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.util.*;
import java.time.LocalDate;

@Service
@Transactional
@lombok.RequiredArgsConstructor
public class Operaciones {
 private final ClienteRepository clientes;
 private final PrestamoRepository prestamos;
 private final PrestamoService cartera;
 private final BienRepository bienes;
 private final PlanPagoRepository planes;
 private final EventoRepository eventos;
 private final ObjectMapper json;

 static void exigir(boolean valor,String mensaje){
  if(!valor)throw new ResponseStatusException(HttpStatus.BAD_REQUEST,mensaje);
 }
 private ResponseStatusException ausente(){
  return new ResponseStatusException(HttpStatus.NOT_FOUND,"Operación no encontrada");
 }
 private String serializar(Object o){
  try{return json.writeValueAsString(o);}catch(Exception ex){throw new IllegalStateException(ex);}
 }
 private void registrar(String mail,Long credito,String accion,String detalle){
  var e=new Evento();e.titular=mail;e.credito=credito;e.accion=accion;e.detalle=detalle;eventos.save(e);
 }
 public List<Map<String,Object>> inventario(String email){
  return bienes.findByTitularOrderByIdDesc(email).stream().map(this::vista).toList();
 }
 private Map<String,Object> vista(Bien b){
  Map<String,Object> m=new LinkedHashMap<>();
  m.put("id",b.id);m.put("clienteId",b.cliente.id);m.put("nombre",b.cliente.nombre);
  m.put("prestamoId",b.prestamo==null?null:b.prestamo.id);
  m.put("tipo",b.tipo);m.put("estado",b.estado);m.put("objeto",b.objeto);
  m.put("categoria",b.categoria);m.put("serie",b.serie);m.put("ubicacion",b.ubicacion);
  m.put("valor",b.valor);m.put("oferta",b.oferta);m.put("excedente",b.excedente);
  m.put("fecha",b.fecha);m.put("cerrado",b.cerrado);m.put("respuestas",b.respuestas);
  m.put("acuerdo",b.acuerdo);m.put("entrega",b.entrega);
  return m;
 }
 public Map<String,Object> ficha(String email,Long id){
  var b=bienes.findByIdAndTitular(id,email).orElseThrow(this::ausente);
  var m=vista(b);m.put("fotos",b.fotos);m.put("firma",b.firma);return m;
 }
 public Map<String,Object> crear(String email,BienRequest r){
  var c=clientes.findByIdAndTitular(r.clienteId(),email).orElseThrow(this::ausente);
  var b=new Bien();
  b.cliente=c;b.titular=email;b.tipo=r.tipo();b.objeto=r.objeto();
  b.categoria=r.categoria();b.ubicacion=r.ubicacion();b.serie=r.serie();
  b.valor=r.valor();b.oferta=r.oferta();b.fecha=LocalDate.now();
  b.fotos=serializar(r.fotos());b.firma=r.firma();b.respuestas=r.respuestas();b.acuerdo=r.acuerdo();
  b.estado="En custodia";
  if(!b.tipo.equals("TASACION")){
   exigir(r.confirmado()&&b.acuerdo!=null&&!b.acuerdo.isBlank(),"Confirma la revisión física y el acuerdo");
   exigir(b.oferta<=b.valor,"El importe supera la valoración acordada");
  }
  switch(b.tipo){
   case "TASACION" -> b.estado="Propuesta";
   case "EMPENO" -> {
    var credito=cartera.crear(email,new PrestamoRequest(c.id,b.oferta,r.interes(),1,b.fecha,r.plazo(),"Empeño",r.firma()));
    b.prestamo=prestamos.findById(credito.id()).orElseThrow();
   }
   default -> {
    exigir(r.prestamoId()!=null,"Selecciona una deuda");
    var p=prestamos.findByIdAndClienteTitular(r.prestamoId(),email).orElseThrow(this::ausente);
    exigir(p.cliente.id.equals(c.id),"El préstamo pertenece a otro cliente");
    long saldo=cartera.obtener(email,p.id).saldo();
    exigir(saldo>0&&Objects.equals(r.saldoEsperado(),saldo),"Saldo modificado. Vuelve a consultar el préstamo");
    b.prestamo=p;
    if(b.tipo.equals("DACION")){
     b.excedente=Math.max(0,b.oferta-saldo);
     var actualizado=cartera.pagar(email,p.id,new PagoRequest(Math.min(saldo,b.oferta),"Dación en pago",b.objeto,b.fecha,""));
     b.pagoId=actualizado.pagos().getFirst().id();
     b.estado=b.excedente>0?"Excedente pendiente":"Recibido como pago";
    }
   }
  }
  bienes.save(b);
  registrar(email,b.prestamo==null?null:b.prestamo.id,b.tipo+" #"+b.id,b.acuerdo);
  return vista(b);
 }
 public Map<String,Object> cerrar(String email,Long id,String evidencia){
  var b=bienes.findByIdAndTitular(id,email).orElseThrow(this::ausente);
  exigir(evidencia!=null&&!evidencia.isBlank()&&evidencia.length()<2000,"Indica constancia o referencia");
  exigir(b.cerrado==null,"Operación cerrada");
  if(b.tipo.equals("DACION")){
   exigir(b.excedente>0,"Sin excedente"); b.estado="Excedente devuelto";
  }else if(b.tipo.equals("TASACION"))b.estado="Archivada";
  else{
   exigir(cartera.obtener(email,b.prestamo.id).saldo()==0,"Aún hay saldo pendiente");
   b.estado="Devuelto";
  }
  b.cerrado=LocalDate.now();b.entrega=evidencia;
  registrar(email,b.prestamo==null?null:b.prestamo.id,b.estado+" #"+id,evidencia);return vista(b);
 }
 public PrestamoResponse reprogramar(String email,Long id,PlanRequest r){
  var p=prestamos.findByIdAndClienteTitular(id,email).orElseThrow(this::ausente);
  var d=cartera.obtener(email,id);
  exigir(d.saldo()==r.saldo()&&d.saldo()>=r.cantidad(),"Saldo modificado o insuficiente");
  var plan=new PlanPago();plan.credito=p;plan.cubierto=d.total()-d.saldo();plan.saldo=d.saldo();
  plan.primero=r.primero();plan.dias=r.dias();plan.cantidad=r.cantidad();
  plan.anterior=serializar(d.cuotas());plan.motivo=r.motivo();plan.firma=r.firma();
  planes.save(plan);
  registrar(email,id,"Reprogramación",plan.motivo);
  return cartera.obtener(email,id);
 }
 public List<Map<String,Object>> historial(String email,Long id){
  cartera.obtener(email,id);
  return planes.findByCreditoIdOrderByIdDesc(id).stream().map(x->Map.<String,Object>of(
    "motivo",x.motivo,"saldo",x.saldo,"anterior",x.anterior,"primero",x.primero,
    "cantidad",x.cantidad,"dias",x.dias,"firma",Objects.toString(x.firma,""))).toList();
 }
}
