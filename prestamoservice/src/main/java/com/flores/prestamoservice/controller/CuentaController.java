package com.flores.prestamoservice.controller;

import org.springframework.web.bind.annotation.*;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.boot.ApplicationRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;
import java.time.*;
import java.util.*;
import java.security.Principal;
import com.flores.prestamoservice.repository.*;
import com.flores.prestamoservice.entity.*;

@RestController
@lombok.RequiredArgsConstructor
@Transactional
public class CuentaController {
 private final UsuarioRepository usuarios;
 private final EventoRepository eventos;
 private final PasswordEncoder encoder;

 @Bean ApplicationRunner administrador(@Value("${ADMIN_EMAIL:}") String email,@Value("${ADMIN_PASSWORD:}") String clave){
  return args->{
   String correo=email.trim().toLowerCase(Locale.ROOT);
   if(!correo.isBlank()&&clave.length()>=12&&usuarios.findByEmail(correo).isEmpty()){
    var u=new Usuario();u.setEmail(correo);u.setNombre("Administración");u.setRol("ADMIN");
    u.setEstado("INTERNA");u.setPassword(encoder.encode(clave));usuarios.save(u);
   }
  };
 }
 private Usuario usuario(Principal p){return usuarios.findByEmail(p.getName()).orElseThrow();}
 private void comprobar(boolean ok){if(!ok)throw new ResponseStatusException(HttpStatus.BAD_REQUEST,"Revisa datos, permisos o estado");}
 private Map<String,Object> ficha(Usuario u){
  Map<String,Object> m=new HashMap<>();
  m.put("id",u.getId());m.put("rol",u.getRol());m.put("nombre",u.getNombre());m.put("email",u.getEmail());
  m.put("estado",u.getEstado());m.put("hasta",u.getHasta());m.put("ruc",u.getRuc());m.put("negocio",u.getNegocio());
  m.put("sbs",u.getSbs());m.put("telefono",u.getTelefono());m.put("ubicacion",u.getUbicacion());
  m.put("aceptado",u.getAceptado());m.put("versionLegal",u.getVersionLegal());
  return m;
 }
 private Evento evento(String autor,String accion,String detalle){
  var e=new Evento();e.accion=accion;e.titular=autor;e.detalle=detalle;return eventos.save(e);
 }
 @PostMapping("/cuenta/respaldo")
 public Object respaldo(Principal p,@RequestBody Map<String,String> r){
  var u=usuario(p);
  comprobar(!"SUSPENDIDA".equals(u.getEstado())&&encoder.matches(r.getOrDefault("password",""),u.getPassword()));
  var codigo=UUID.randomUUID().toString();
  u.setRecuperacion(encoder.encode(codigo));
  return Map.of("codigo",codigo);
 }
 @PostMapping("/auth/recuperar")
 public Object recuperar(@RequestBody Map<String,String> r){
  var u=usuarios.bloquear(r.getOrDefault("email","").trim().toLowerCase(Locale.ROOT))
   .orElseThrow(()->new ResponseStatusException(HttpStatus.BAD_REQUEST,"Correo o código inválido"));
  String clave=r.getOrDefault("password","");
  comprobar(clave.length()>=8&&clave.getBytes(java.nio.charset.StandardCharsets.UTF_8).length<=72
    &&u.getRecuperacion()!=null&&encoder.matches(r.getOrDefault("codigo",""),u.getRecuperacion()));
  u.setRecuperacion(null);u.setPassword(encoder.encode(clave));u.setRevision(Objects.requireNonNullElse(u.getRevision(),0)+1);
  evento(u.getEmail(),"Se restableció el acceso","Sesiones anteriores invalidadas");
  return Map.of("ok",true);
 }
 @GetMapping("/salud") public Object salud(){return Map.of("estado","ok","version","3.0");}
 @GetMapping("/cuenta") public Object cuenta(Principal p){
  var u=usuario(p);var m=ficha(u);m.put("ajustes",u.getAjustes());return m;
 }
 @PutMapping("/cuenta") public Object guardar(Principal p,@RequestBody Map<String,String> r){
  var u=usuario(p);comprobar(!"SUSPENDIDA".equals(u.getEstado()));
  for(String valor:r.values())comprobar(valor!=null&&valor.length()<=2200000);
  if(r.containsKey("ajustes"))u.setAjustes(r.get("ajustes"));
  if(r.containsKey("negocio")){
   comprobar(!r.get("negocio").isBlank()&&r.getOrDefault("ruc","").matches("[0-9]{11}")&&!r.getOrDefault("sbs","").isBlank());
   u.setNegocio(r.get("negocio"));u.setRuc(r.get("ruc"));u.setSbs(r.get("sbs"));u.setTelefono(r.get("telefono"));
   u.setUbicacion(r.get("ubicacion"));u.setConstancia(r.get("constancia"));u.setEstado("PENDIENTE");
   evento(p.getName(),"Solicitud empresarial",u.getNegocio());
  }
  if("3.0".equals(r.get("version"))){u.setVersionLegal("3.0");u.setAceptado(Instant.now());}
  return ficha(u);
 }
 @PostMapping("/cuenta/renovar") public Object renovar(Principal p){
  var u=usuario(p);comprobar(!"SUSPENDIDA".equals(u.getEstado()));
  var hoy=LocalDate.now();
  u.setHasta((u.getHasta()==null||u.getHasta().isBefore(hoy)?hoy:u.getHasta()).plusMonths(1));
  evento(p.getName(),"Renovación simulada","39.90");return ficha(u);
 }
 @GetMapping("/admin/negocios") public Object lista(){
  return usuarios.findAll().stream().filter(u->!"ADMIN".equals(u.getRol())).map(this::ficha).toList();
 }
 @GetMapping("/admin/negocios/{id}") public Object constancia(@PathVariable Long id){
  var u=usuarios.findById(id).orElseThrow();return Map.of("constancia",Objects.toString(u.getConstancia(),""));
 }
 @PutMapping("/admin/negocios/{id}") public Object cambio(Principal p,@PathVariable Long id,@RequestBody Map<String,String> r){
  var u=usuarios.findById(id).orElseThrow(()->new ResponseStatusException(HttpStatus.NOT_FOUND));
  String estado=r.getOrDefault("estado","");
  comprobar(!"ADMIN".equals(u.getRol())&&Set.of("APROBADA DEMO","OBSERVADA","SUSPENDIDA","DEMO").contains(estado));
  if(estado.equals("APROBADA DEMO"))comprobar(u.getRuc()!=null&&!r.getOrDefault("motivo","").isBlank());
  u.setEstado(estado);evento(p.getName(),estado+" #"+id,r.get("motivo"));return ficha(u);
 }
 @GetMapping("/admin/eventos") public Object logs(){return eventos.findTop100ByOrderByIdDesc();}
 @GetMapping("/admin/denuncias") public Object reclamos(){return eventos.findByAccionOrderByIdDesc("Denuncia");}
 @PostMapping("/denuncias") public Object denuncia(@RequestBody Map<String,String> r){
  var t=r.getOrDefault("detalle","");comprobar(!t.isBlank()&&t.length()<=3000);
  return Map.of("codigo",evento("Canal público","Denuncia",t).id);
 }
 @GetMapping(value="/denuncias",produces="text/html;charset=UTF-8") public String canal(){
  return """
    <!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width">
    <title>Préstamo Rápido · Reportes</title><body style="font:18px system-ui;color:#064e3b;margin:8% auto;padding:20px;max-width:560px">
    <h1>Reporte reservado</h1><p>Prototipo académico. Usa datos ficticios. Incluye el código del negocio y describe el incidente sin documentos ni claves. Solo administración revisará este mensaje.</p>
    <form><textarea required maxlength="3000" rows="9" style="width:100%"></textarea><button style="padding:14px">Enviar reporte</button></form>
    <p id="estado"></p><script>document.querySelector('form').onsubmit=async e=>{
      e.preventDefault();const t=document.querySelector('textarea');
      try{const r=await fetch('/denuncias',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({detalle:t.value})});
      if(!r.ok)throw Error(); document.querySelector('#estado').innerText='Reporte #'+(await r.json()).codigo;t.value='';}
      catch{document.querySelector('#estado').innerText='No se envió. Reintenta.'}
    }</script></body></html>
    """;
 }
 @GetMapping("/catalogo") public Object precios(){
  return eventos.findByAccionOrderByIdDesc("Precios").stream().findFirst().map(e->e.detalle).orElse("{}");
 }
 @PutMapping("/admin/catalogo") public Object precios(Principal p,@RequestBody Map<String,Long> r) throws Exception{
  comprobar(r.size()<=100&&r.values().stream().allMatch(v->v>0&&v<=9999999999L));
  evento(p.getName(),"Precios",new com.fasterxml.jackson.databind.ObjectMapper().writeValueAsString(r));return r;
 }
}

