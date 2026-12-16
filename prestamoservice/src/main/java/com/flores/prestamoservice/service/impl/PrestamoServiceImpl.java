package com.flores.prestamoservice.service.impl;

import com.flores.prestamoservice.dto.*;
import com.flores.prestamoservice.entity.*;
import java.util.*;
import com.flores.prestamoservice.repository.*;
import com.flores.prestamoservice.service.PrestamoService;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.stereotype.Service;

@Service
@Transactional
@lombok.RequiredArgsConstructor
public class PrestamoServiceImpl implements PrestamoService {
 private final ClienteRepository clientes;
 private final PrestamoRepository prestamos;
 private final PagoRepository pagos;

 private final PlanPagoRepository planes;
 private final BienRepository bienes;
 private final EventoRepository eventos;

 private ResponseStatusException ausente(){
  return new ResponseStatusException(HttpStatus.NOT_FOUND,"Registro no encontrado");
 }
 private void validar(boolean ok,String mensaje){
  if(!ok) throw new ResponseStatusException(HttpStatus.BAD_REQUEST,mensaje);
 }
 private Cliente cliente(Long id,String email){
  return clientes.findByIdAndTitular(id,email).orElseThrow(this::ausente);
 }
 private Prestamo buscar(Long id,String email){
  return prestamos.findByIdAndClienteTitular(id,email).orElseThrow(this::ausente);
 }
 private Pago pago(Long id,Long pagoId){
  return pagos.findById(pagoId).filter(p->p.prestamo.id.equals(id)).orElseThrow(this::ausente);
 }
 private void sinPagos(Long id){
  validar(!planes.existsByCreditoId(id)&&!bienes.existsByPrestamoId(id),"Hay acuerdos asociados");
  validar(pagos.findByPrestamoIdOrderByIdDesc(id).isEmpty(),"El préstamo tiene historial de pagos");
 }
 private String imagen(String valor){
  if(valor==null || valor.isEmpty()) return "";
  try {
   byte[] bytes=Base64.getDecoder().decode(valor);
   validar(bytes.length>8 && ((bytes[0]==-1 && bytes[1]==-40) ||
    (bytes[0]==-119 && bytes[1]==80)),"Usa una imagen JPG o PNG");
   return valor;
  } catch(IllegalArgumentException ex){
   throw new ResponseStatusException(HttpStatus.BAD_REQUEST,"Imagen no válida");
  }
 }
 private Cliente guardar(Cliente c,ClienteRequest r,String email){
  c.titular=email;
  if(c.informado==null)c.informado=java.time.Instant.now();
  c.nombre=r.nombre().trim();
  c.dni=r.dni();
  c.telefono=r.telefono();
  c.direccion=r.direccion();
  c.observaciones=r.observaciones();
  c.foto=imagen(r.foto());
  c.portada=imagen(r.portada());
  c.documento=imagen(r.documento());
  return clientes.save(c);
 }
 private PrestamoResponse guardar(Prestamo p,PrestamoRequest r,String email){
  p.cliente=cliente(r.clienteId(),email);
  p.capital=r.capital();
  p.interes=r.interes();
  p.semanas=r.semanas();
  p.inicio=r.inicio();
  p.dias=r.dias()==null?7:r.dias();
  p.medio=r.medio();
  p.firma=imagen(r.firma());
  // Centimos y puntos básicos. Redondeo HALF_UP con enteros positivos.
  p.total=p.capital+(p.capital*p.interes+5000)/10000;
  validar(p.total>=p.semanas,"El importe no alcanza un céntimo por cuota");
  return detalle(prestamos.save(p));
 }
 private PrestamoResponse detalle(Prestamo p){
  var historial=pagos.findByPrestamoIdOrderByIdDesc(p.id);
  long abonado=historial.stream().filter(x->x.motivo==null).mapToLong(x->x.monto).sum();
  long saldo=p.total-abonado;
  var plan=planes.findFirstByCreditoIdOrderByIdDesc(p.id).orElse(null);
  int dias=p.dias==null?7:p.dias;
  int cantidad=p.semanas;
  long distribuible=p.total;
  if(plan!=null){
   dias=plan.dias;
   cantidad=plan.cantidad;
   distribuible=plan.saldo;
   abonado-=plan.cubierto;
  }
  long base=distribuible/cantidad;
  var cuotas=new ArrayList<PrestamoResponse.Cuota>();
  // Cada abono cubre primero la cuota pendiente más antigua.
  for(int i=1;i<=cantidad;i++){
   long monto=i==p.semanas?p.total-base*(i-1):base;
   long aplicado=Math.min(abonado,monto);
   cuotas.add(new PrestamoResponse.Cuota(i,plan!=null?plan.primero.plusDays((long)(i-1)*dias):dias==0?p.inicio.plusMonths(i):p.inicio.plusDays((long)i*dias),monto,aplicado));
   abonado-=aplicado;
  }
  var abonos=historial.stream().map(x->new PrestamoResponse.Abono(x.id,x.monto,x.metodo,x.nota,
    x.fecha,x.motivo,!x.comprobante.isEmpty())).toList();
  return new PrestamoResponse(p.id,p.cliente.id,p.cliente.nombre,p.capital,p.interes,p.semanas,
    p.inicio,p.total,saldo,cuotas,abonos,dias,p.medio,p.firma,
    plan!=null||!abonos.isEmpty()||bienes.existsByPrestamoId(p.id),plan!=null);
 }

 @Override
 public List<Cliente> clientes(String email) {
  var e=new Evento(); e.titular=email; e.accion="Consulta de directorio";eventos.save(e);
  return clientes.findByTitularOrderByNombre(email);
 }

 @Override
 public Cliente crearCliente(String email, ClienteRequest r) {
  return guardar(new Cliente(),r,email);
 }

 @Override
 public Cliente editarCliente(String email, Long id,ClienteRequest r) {
  return guardar(cliente(id,email),r,email);
 }

 @Override
 public void borrarCliente(String email, Long id) {
  var c=cliente(id,email);
  validar(!prestamos.existsByClienteId(id),"Hay préstamos asociados");
  validar(!bienes.existsByClienteId(id),"Hay objetos registrados");clientes.delete(c);
 }

 @Override
 public List<PrestamoResponse> listar(String email) {
  return prestamos.findByClienteTitularOrderByIdDesc(email).stream().map(this::detalle).toList();
 }

 @Override
 public ResumenResponse resumen(String email) {
  var lista=listar(email);
  long total=lista.stream().mapToLong(PrestamoResponse::total).sum();
  long saldo=lista.stream().mapToLong(PrestamoResponse::saldo).sum();
  long capital=lista.stream().mapToLong(PrestamoResponse::capital).sum();
  return new ResumenResponse(total,saldo,total-saldo,capital,total-capital);
 }

 @Override
 public PrestamoResponse obtener(String email, Long id) {
  return detalle(buscar(id,email));
 }

 @Override
 public PrestamoResponse crear(String email, PrestamoRequest r) {
  return guardar(new Prestamo(),r,email);
 }

 @Override
 public PrestamoResponse editar(String email, Long id,PrestamoRequest r) {
  var p=buscar(id,email);
  sinPagos(id);
  return guardar(p,r,email);
 }

 @Override
 public void borrar(String email, Long id) {
  var p=buscar(id,email);
  sinPagos(id);
  prestamos.delete(p);
 }

 @Override
 public PrestamoResponse pagar(String email, Long id,PagoRequest r) {
  var p=buscar(id,email);
  validar(r.monto()<=detalle(p).saldo(),"El abono supera el saldo");
  var pago=new Pago();
  pago.prestamo=p;
  pago.monto=r.monto();
  pago.fecha=r.fecha();
  pago.metodo=r.metodo();
  pago.nota=r.nota();
  pago.comprobante=imagen(r.comprobante());
  pagos.save(pago);
  return detalle(p);
 }

 @Override
 public PrestamoResponse anular(String email, Long id,Long pagoId,Map<String,String> r) {
  var p=buscar(id,email);
  validar(!bienes.existsByPagoId(pagoId),"La dación requiere revisión del acuerdo");
  var pago=pago(id,pagoId);
  var plan=planes.findFirstByCreditoIdOrderByIdDesc(id).orElse(null);
  validar(plan==null||detalle(p).total()-detalle(p).saldo()-pago.monto>=plan.cubierto,"Este pago respalda una reprogramación");
  String motivo=r.get("motivo");
  validar(pago.motivo==null && motivo!=null && !motivo.isBlank() && motivo.length()<=250,"Indica un motivo válido para un pago activo");
  pago.motivo=motivo;
  return detalle(p);
 }

 @Override
 public Map<String,String> comprobante(String email, Long id,Long pagoId) {
  buscar(id,email);
  return Map.of("imagen",pago(id,pagoId).comprobante);
 }

}

